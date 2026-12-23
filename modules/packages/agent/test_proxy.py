import json
import unittest
from pathlib import Path
from unittest.mock import MagicMock, patch

from aiohttp import web
from aiohttp.test_utils import TestClient, TestServer
from proxy import LIMIT, application, public_ip

POLICY = json.loads(Path(__file__).with_name("policy.json").read_text())


class ProxyTests(unittest.TestCase):
    def test_exact_domains(self):
        domains = (
            POLICY["docs"]
            + POLICY["registries"]
            + POLICY["github"]
            + list(POLICY["services"])
        )
        self.assertEqual(len(domains), len(set(domains)))
        for host in domains:
            self.assertRegex(host, r"^([a-z0-9-]+\.)+[a-z]{2,63}$")

    @patch("socket.gethostbyname")
    def test_reject_before_connect(self, resolve):
        for ip in (
            "127.0.0.1",
            "10.10.20.128",
            "100.64.0.1",
            "169.254.169.254",
            "168.63.129.16",
            "224.0.0.1",
        ):
            resolve.return_value = ip
            with self.subTest(ip=ip), self.assertRaises(web.HTTPForbidden):
                public_ip("docs.example")


class RequestTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        policy = {**POLICY, "services": {"model.example": {"paths": ["/v1/chat"]}}}
        app = application(policy, {"model.example": "synthetic-host-value"}, True)
        self.client = TestClient(TestServer(app))
        await self.client.start_server()
        self.addAsyncCleanup(self.client.close)

    @patch("socket.gethostbyname")
    async def test_deny_before_dns(self, resolve):
        for host, method, path in (
            ("github.com.evil", "GET", "/"),
            ("github.com:8443", "GET", "/"),
            ("localhost", "GET", "/"),
            ("api.github.com", "POST", "/repos"),
            ("github.com", "POST", "/owner/repo/git-receive-pack"),
            ("model.example", "POST", "/v1/admin"),
            ("model.example", "GET", "/v1/chat"),
            ("model.example", "POST", "/v1/chat?extra=1"),
        ):
            headers = {"Host": host, "Authorization": "Bearer proxy-managed"}
            response = await self.client.request(method, path, headers=headers)
            self.assertEqual(response.status, 403, host)
        response = await self.client.post("/v1/chat", headers={"Host": "model.example"})
        self.assertEqual(response.status, 403)
        resolve.assert_not_called()

    @patch("socket.gethostbyname", return_value="1.1.1.1")
    @patch("proxy.aiohttp.ClientSession")
    async def test_substitute_only_for_bound_service(self, session, resolve):
        send = MagicMock()
        session.return_value.__aenter__.return_value.request = send
        upstream = MagicMock()
        send.return_value.__aenter__.return_value = upstream
        upstream.status = 200
        upstream.content_length = 2
        upstream.headers = {"Authorization": "Bearer synthetic-host-value"}
        upstream.content.iter_chunked.return_value.__aiter__.return_value = [b"ok"]
        headers = {"Host": "model.example", "Authorization": "Bearer proxy-managed"}
        response = await self.client.post("/v1/chat", headers=headers, data=b"{}")
        self.assertEqual(await response.read(), b"ok")
        self.assertNotIn("Authorization", response.headers)
        resolve.assert_called_once_with("model.example")
        self.assertEqual(str(send.call_args.args[1]), "https://1.1.1.1/v1/chat")
        sent = send.call_args.kwargs
        self.assertEqual(sent["server_hostname"], "model.example")
        self.assertEqual(
            sent["headers"]["Authorization"], "Bearer synthetic-host-value"
        )
        self.assertFalse(sent["allow_redirects"])
        headers["Host"] = "github.com"
        response = await self.client.get("/", headers=headers)
        self.assertEqual(response.status, 200)
        self.assertNotIn("Authorization", send.call_args.kwargs["headers"])
        upstream.content_length = LIMIT + 1
        response = await self.client.get("/", headers=headers)
        self.assertEqual(response.status, 502)
