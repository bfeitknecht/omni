import unittest
from unittest.mock import MagicMock, patch

from proxy import LIMIT, download


class ProxyTests(unittest.TestCase):
    @patch("socket.gethostbyname")
    def test_reject_before_dns(self, resolve):
        for url in (
            "http://docs.example/",
            "https://docs.example.evil/",
            "https://docs.example@other.example/",
            "https://docs.example:8443/",
            "https://docs.example//other.example/",
            "https://docs.example/\r\nHost: other.example",
        ):
            with self.subTest(url=url), self.assertRaises(ValueError):
                download("docs.example", url, None)
        resolve.assert_not_called()

    @patch("socket.create_connection")
    @patch("socket.gethostbyname")
    def test_reject_before_connect(self, resolve, connect):
        for ip in (
            "127.0.0.1",
            "10.10.20.128",
            "100.64.0.1",
            "169.254.169.254",
            "168.63.129.16",
            "224.0.0.1",
        ):
            resolve.return_value = ip
            with self.subTest(ip=ip), self.assertRaises(ValueError):
                download("docs.example", "https://docs.example/", None)
        connect.assert_not_called()

    @patch("proxy.http.client.HTTPResponse")
    @patch("socket.create_connection")
    @patch("socket.gethostbyname", return_value="1.1.1.1")
    def test_pin_address_and_limit_response(self, resolve, connect, response):
        tls = MagicMock()
        reply = response.return_value.__enter__.return_value
        reply.status = 200
        reply.length = 0
        reply.read.return_value = b"hello"
        args = ("docs.example", "https://docs.example/page", tls)
        self.assertEqual(download(*args), b"hello")
        resolve.assert_called_once_with("docs.example")
        connect.assert_called_once_with(("1.1.1.1", 443), timeout=10)
        self.assertEqual(
            tls.wrap_socket.call_args.kwargs["server_hostname"], "docs.example"
        )
        reply.read.assert_called_once_with(LIMIT + 1)
        for status, left, size in [(302, 0, 0), (200, 1, 0), (200, 0, LIMIT + 1)]:
            reply.status = status
            reply.length = left
            reply.read.return_value = bytes(size)
            with self.assertRaises(ValueError):
                download(*args)
