#!/usr/bin/env bash
# Web Gateway entrypoint — resolve the TLS cert at *container start*, then hand off
# to the base image's real entrypoint (/startWebGateway, a compiled binary).
#
# Why runtime and not build time: a production deployment must be able to supply its
# own CA-issued cert without rebuilding the image and without its private key ever
# landing in a committed image layer. So the cert is decided here, every start.
#
# Resolution order (idempotent):
#   1. BYO:   if /certs/server.crt AND /certs/server.key are both mounted, use those
#             (copied to the canonical path Apache references; key locked to 600).
#   2. Fresh: else if no self-signed cert exists yet, generate one (CN+SAN=$TLS_HOST).
#   3. Keep:  else reuse the self-signed cert already in the writable layer.
#
# The canonical path pair CSP.conf points at. Renamed from the old localhost.* so the
# filename no longer implies a hostname.
set -euo pipefail

CRT=/opt/webgateway/bin/server.crt
KEY=/opt/webgateway/bin/server.key
BYO_CRT=/certs/server.crt
BYO_KEY=/certs/server.key
TLS_HOST="${TLS_HOST:-fhir-hackathon-2027.local}"

if [ -f "$BYO_CRT" ] && [ -f "$BYO_KEY" ]; then
    # 1. Bring-your-own CA-issued cert. Copy (don't symlink) so the key's mode is ours
    # to tighten and a read-only mount still works. Re-copied every start → a renewed
    # cert is picked up on restart.
    echo "[entrypoint] using mounted cert from /certs (BYO)"
    cp "$BYO_CRT" "$CRT"
    cp "$BYO_KEY" "$KEY"
elif [ ! -f "$CRT" ] || [ ! -f "$KEY" ]; then
    # 2. No cert supplied and none generated yet → self-signed, identity = $TLS_HOST.
    # Same parameters as the old build-time line: unencrypted key (-nodes) so Apache
    # starts without a passphrase prompt; leaf cert (CA:FALSE); rsa:3072; 365 days.
    echo "[entrypoint] generating self-signed cert for CN=$TLS_HOST"
    openssl req -x509 -newkey rsa:3072 -sha256 -days 365 -nodes \
        -keyout "$KEY" \
        -out    "$CRT" \
        -subj   "/C=FI/ST=Finland/L=Demo/O=Demo/OU=Demo/CN=$TLS_HOST" \
        -addext "subjectAltName=DNS:$TLS_HOST,DNS:localhost" \
        -addext "basicConstraints=CA:FALSE"
else
    # 3. Self-signed cert already present (survives a bare `docker restart`; the
    # writable layer — and thus this cert — resets on recreate/--build).
    echo "[entrypoint] reusing existing self-signed cert"
fi

chmod 600 "$KEY"

exec /startWebGateway "$@"
