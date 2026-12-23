#!/usr/bin/env bash
set -euo pipefail

# Only the launcher builds the outer archive. The worker unpacks project files.
cd /home/worker
tar -xf /dev/vdb
chmod a+r argv
if [[ -f source.tar ]]; then chmod a+r source.tar; fi
if [[ -f cert.pem ]]; then
  cat /etc/ssl/certs/ca-certificates.crt cert.pem >/run/ca-bundle.crt
  chmod 644 /run/ca-bundle.crt cert.pem bindings
  mount --bind /run/ca-bundle.crt /etc/ssl/certs/ca-certificates.crt
  socat TCP4-LISTEN:443,bind=127.0.0.1,reuseaddr,fork VSOCK-CONNECT:2:8080 &
fi

# Read one extra byte to distinguish excessive output from a full result.
limit=4000000
status=0
runuser -u worker -- bash "$TASK" 2>&1 | head -c "$((limit + 1))" >/run/result || status=$?
if (($(stat -c %s /run/result) > limit)); then
  echo "agent: output exceeded 4 MB" >/run/result
  status=1
fi
{
  echo "agent $status"
  cat /run/result
} | dd of=/dev/vdc conv=fsync status=none
