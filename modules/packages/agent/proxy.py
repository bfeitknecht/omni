"""Serve one VM. The launcher selects the HTTPS authority, never the guest."""

import http.client
import ipaddress
import socket
import ssl
import sys

LIMIT = 4 * 1024 * 1024


def download(host, url, context):
    prefix = f"https://{host}/"
    if not url.startswith(prefix) or not url.isprintable() or " " in url:
        raise ValueError("denied")
    path = url[len(prefix) - 1 :]
    if path.startswith("//") or "\\" in path or "#" in path:
        raise ValueError("denied")

    # Connect to the address we checked. A second lookup could return a LAN IP.
    address = ipaddress.IPv4Address(socket.gethostbyname(host))
    if not address.is_global or address.is_multicast or str(address) == "168.63.129.16":
        raise ValueError("private destination")
    with (
        socket.create_connection((str(address), 443), timeout=10) as tcp,
        context.wrap_socket(tcp, server_hostname=host) as tls,
    ):
        tls.sendall(
            f"GET {path} HTTP/1.1\r\nHost: {host}\r\nConnection: close\r\n\r\n".encode()
        )
        with http.client.HTTPResponse(tls) as response:
            response.begin()
            if response.status != 200:
                raise ValueError("unexpected status")
            data = response.read(LIMIT + 1)
            if len(data) > LIMIT or response.length:
                raise ValueError("invalid length")
            return data


def serve(cafile, path, host):
    context = ssl.create_default_context(cafile=cafile)
    with socket.socket(socket.AF_UNIX) as server:
        server.bind(path)
        server.listen(1)
        for _ in range(32):
            client, _ = server.accept()
            with client:
                client.settimeout(15)
                try:
                    with client.makefile("rb") as stream:
                        line = stream.readline(4097)
                    if not line.endswith(b"\n") or len(line) > 4096:
                        continue
                    data = download(host, line[:-1].decode("ascii"), context)
                    client.sendall(len(data).to_bytes(4) + data)
                except (ValueError, OSError, http.client.HTTPException):
                    # Do not send host details or untrusted errors across the boundary.
                    continue


if __name__ == "__main__":
    serve(*sys.argv[1:])
