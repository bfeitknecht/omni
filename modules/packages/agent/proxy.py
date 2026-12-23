"""One HTTPS reverse proxy per VM. Only the host supplies policy and keys."""

import asyncio
import ipaddress
import json
import logging
import re
import socket
import ssl
import sys
from pathlib import Path

import aiohttp
from aiohttp import web
from yarl import URL

LIMIT = 64 * 1024 * 1024
READ_HEADERS = {"accept", "content-type", "git-protocol", "range", "user-agent"}
RESPONSE_HEADERS = {
    "content-type",
    "content-range",
    "location",
    "etag",
    "last-modified",
    "cache-control",
    "content-encoding",
}


def public_ip(host):
    address = ipaddress.IPv4Address(socket.gethostbyname(host))
    if not address.is_global or address.is_multicast or str(address) == "168.63.129.16":
        raise web.HTTPForbidden()
    return str(address)


def authorize(request, policy, keys):
    host = request.headers.get("Host", "").lower().removesuffix(":443")
    path = request.raw_path
    if (
        not path.startswith("/")
        or path.startswith("//")
        or "\\" in path
        or request.headers.get("Content-Encoding")
        or len(request.headers.getall("Host", [])) != 1
    ):
        raise web.HTTPForbidden()
    headers = {k: v for k, v in request.headers.items() if k.lower() in READ_HEADERS}
    headers["Host"] = host
    service = policy["services"].get(host)
    if service:
        if (
            request.method != "POST"
            or path not in service["paths"]
            or request.headers.getall("Authorization", []) != ["Bearer proxy-managed"]
        ):
            raise web.HTTPForbidden()
        headers["Authorization"] = "Bearer " + keys[host]
    elif host == "github.com" and host in policy["github"] and request.method == "POST":
        # Smart HTTP uses POST even for read-only clones.
        if not re.fullmatch(r"/[\w.-]+/[\w.-]+/git-upload-pack", path):
            raise web.HTTPForbidden()
    elif request.method not in ("GET", "HEAD") or host not in (
        policy["docs"] + policy["github"] + policy["registries"]
    ):
        raise web.HTTPForbidden()
    return headers


def application(policy, keys, context):
    slots = asyncio.Semaphore(8)

    async def forward(request):
        headers = authorize(request, policy, keys)
        host = headers["Host"]
        if slots.locked():
            raise web.HTTPServiceUnavailable()
        async with slots:
            try:
                # Pin the checked address. Use the original host for TLS and HTTP.
                ip = await asyncio.to_thread(public_ip, host)
                target = URL(f"https://{ip}{request.raw_path}", encoded=True)
                async with (
                    aiohttp.ClientSession(
                        timeout=aiohttp.ClientTimeout(total=60),
                        auto_decompress=False,
                        skip_auto_headers={"Accept-Encoding"},
                    ) as session,
                    session.request(
                        request.method,
                        target,
                        headers=headers,
                        data=await request.read(),
                        allow_redirects=False,
                        ssl=context,
                        server_hostname=host,
                    ) as upstream,
                ):
                    if upstream.content_length and upstream.content_length > LIMIT:
                        raise web.HTTPBadGateway()
                    response = web.StreamResponse(
                        status=upstream.status,
                        headers={
                            k: v
                            for k, v in upstream.headers.items()
                            if k.lower() in RESPONSE_HEADERS
                        },
                    )
                    await response.prepare(request)
                    count = 0
                    async for chunk in upstream.content.iter_chunked(65536):
                        count += len(chunk)
                        if count > LIMIT:
                            request.transport.close()
                            break
                        await response.write(chunk)
                    return response
            except (aiohttp.ClientError, OSError, ValueError):
                raise web.HTTPBadGateway() from None

    app = web.Application(
        client_max_size=8 * 1024 * 1024, handler_args={"auto_decompress": False}
    )
    app.router.add_route("*", "/{path:.*}", forward)
    return app


def serve(cafile, policy_file, directory):
    policy = json.loads(Path(policy_file).read_text())
    keys = {host: input() for host in policy["services"]}
    work = Path(directory)
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.load_cert_chain(work / "cert.pem", work / "tls.key")
    app = application(policy, keys, ssl.create_default_context(cafile=cafile))
    # Never log request targets, headers or exceptions from untrusted clients.
    logging.disable(logging.CRITICAL)
    web.run_app(
        app,
        path=str(work / "fetch_8080"),
        ssl_context=tls,
        access_log=None,
        print=None,
        shutdown_timeout=1,
    )


if __name__ == "__main__":
    serve(*sys.argv[1:])
