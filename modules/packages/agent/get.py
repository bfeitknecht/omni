"""Download one approved HTTPS URL through the per-task host proxy."""

import socket
import sys

if len(sys.argv) != 2:
    sys.exit("Usage: agent-get https://host/path")
try:
    with socket.socket(socket.AF_VSOCK) as client:
        client.settimeout(20)
        client.connect((socket.VMADDR_CID_HOST, 8080))
        client.sendall(sys.argv[1].encode("ascii") + b"\n")
        with client.makefile("rb") as stream:
            header = stream.read(4)
            size = int.from_bytes(header)
            data = stream.read(size)
            if len(header) != 4 or len(data) != size:
                sys.exit("agent-get: denied or download failed")
            sys.stdout.buffer.write(data)
except (OSError, UnicodeError):
    sys.exit("agent-get: offline or proxy unavailable")
