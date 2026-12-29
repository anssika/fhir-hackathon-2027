#!/bin/sh
# Host-side smoke test for the Web Gateway — run after `docker compose up -d`.
#
# Verifies the gateway as an EXTERNAL client sees it, over the host port mappings:
# a real TLS handshake, the cert SAN matching the advertised host, and that both
# the HTTP gateway (58041) and direct IRIS (58000) answer. Extend PATH/checks with
# your app's own endpoints (e.g. an OIDC discovery doc, a FHIR metadata call).
#
# GATEWAY TOGGLE: this script mirrors compose. The gateway checks (TLS, SAN, 58042,
# 58041) run only when the `gateway` profile is active — i.e. when COMPOSE_PROFILES
# in .env contains `gateway` (the default). In IRIS-only mode they are SKIPped and
# only the direct-IRIS 58000 check runs. Run from the repo root so .env resolves.
#
# EDITION TOGGLE: the direct-IRIS 58000 check targets IRIS's private web server (PWS),
# which ships ONLY in community editions. Licensed images have no PWS, so nothing
# listens on 58000 and the check is SKIPped there. Edition is read from the active
# IRIS_IMAGE build-arg (community iff the tag contains `community`) — see CUSTOMIZE §7.
#
# PREREQUISITE (one-time host setup — see CUSTOMIZE.md):
#   /etc/hosts must contain:  127.0.0.1  <PROJECT>.local
#
# Exit 0 = all pass; non-zero = at least one failure.
# CUSTOMIZE: set TLS_HOST, and add app-specific checks where marked.

TLS_HOST="fhir-hackathon-2027.local"
TLS_PORT="58042"
PATH_TO_CHECK="/csp/sys/UtilHome.csp"   # CUSTOMIZE: a path your app serves
PASS=0
FAIL=0
SKIP=0

# Gateway mode mirrors compose: on iff COMPOSE_PROFILES (in .env) contains `gateway`.
# Defensive grep (not `source`) so we never execute arbitrary .env content; default
# to ON if .env is absent so an uncustomized run still does the full suite.
PROFILES=$(grep -E '^COMPOSE_PROFILES=' .env 2>/dev/null | head -1 | cut -d= -f2-)
if [ -z "$PROFILES" ] && [ ! -f .env ]; then PROFILES="gateway"; fi
case ",$PROFILES," in
    *,gateway,*|gateway) GATEWAY=1 ;;
    *)                   GATEWAY=0 ;;
esac

# Edition mirrors the active IRIS_IMAGE build-arg: a `compose.yaml` build-arg override
# (CUSTOMIZE §7 path 1b) wins over the Dockerfile's active `ARG IRIS_IMAGE` default.
# COMMUNITY iff that resolved tag contains `community` — only community ships the PWS,
# so only there does 58000 answer. Pure grep (no docker, no eval) keeps the script an
# external client; if neither source is found, assume community (the scaffold default)
# so an uncustomized run still checks 58000.
IRIS_IMAGE=$(grep -E '^[[:space:]]*IRIS_IMAGE:' compose.yaml 2>/dev/null | grep -v '^[[:space:]]*#' | head -1 | cut -d: -f2-)
if [ -z "$IRIS_IMAGE" ]; then
    IRIS_IMAGE=$(grep -E '^ARG IRIS_IMAGE=' Dockerfile 2>/dev/null | head -1 | cut -d= -f2-)
fi
case "$IRIS_IMAGE" in
    *community*) COMMUNITY=1 ;;
    "")          COMMUNITY=1 ;;
    *)           COMMUNITY=0 ;;
esac

ok()   { printf "  PASS  %s\n" "$1"; PASS=$((PASS+1)); }
bad()  { printf "  FAIL  %s\n" "$1"; FAIL=$((FAIL+1)); }
skip() { printf "  SKIP  %s\n" "$1"; SKIP=$((SKIP+1)); }

# Assert an HTTP(S) GET returns a live (non-000) response code.
# $1 = label, $2 = url, $3 = extra curl args (e.g. -k for self-signed)
check_reachable() {
    label="$1"; url="$2"; extra="$3"
    code=$(curl -s $extra -o /dev/null -w "%{http_code}" "$url" 2>/dev/null)
    if [ "$code" != "000" ] && [ -n "$code" ]; then
        ok "$label — reachable (HTTP $code) ($url)"
    else
        bad "$label — unreachable (code '$code') ($url)"
    fi
}

if [ "$GATEWAY" = 1 ]; then
    echo "== Real TLS handshake on ${TLS_HOST}:${TLS_PORT} =="
    if printf "" | openssl s_client -connect "${TLS_HOST}:${TLS_PORT}" \
         -servername "${TLS_HOST}" 2>/dev/null | grep -q "BEGIN CERTIFICATE"; then
        ok "TLS handshake completes on ${TLS_HOST}:${TLS_PORT}"
    else
        bad "no TLS handshake on ${TLS_HOST}:${TLS_PORT}"
    fi

    echo "== Cert SAN matches the advertised host (${TLS_HOST}) =="
    san=$(printf "" | openssl s_client -connect "${TLS_HOST}:${TLS_PORT}" \
            -servername "${TLS_HOST}" 2>/dev/null \
          | openssl x509 -noout -ext subjectAltName 2>/dev/null)
    if printf "%s" "$san" | grep -q "DNS:${TLS_HOST}"; then
        ok "cert SAN includes DNS:${TLS_HOST}"
    else
        bad "cert SAN missing DNS:${TLS_HOST} (got: ${san:-none})"
    fi
else
    echo "== Gateway disabled (COMPOSE_PROFILES has no 'gateway') — IRIS-only mode =="
    skip "TLS handshake on ${TLS_HOST}:${TLS_PORT} (no gateway)"
    skip "cert SAN DNS:${TLS_HOST} (no gateway)"
fi

echo "== Gateway + direct IRIS reachable =="
if [ "$GATEWAY" = 1 ]; then
    check_reachable "HTTPS gateway (58042)" "https://${TLS_HOST}:${TLS_PORT}${PATH_TO_CHECK}" "-k"
    check_reachable "HTTP gateway  (58041)" "http://localhost:58041${PATH_TO_CHECK}" ""
else
    skip "HTTPS gateway (58042) — no gateway"
    skip "HTTP gateway  (58041) — no gateway"
fi
if [ "$COMMUNITY" = 1 ]; then
    check_reachable "direct IRIS   (58000)" "http://localhost:58000${PATH_TO_CHECK}" ""
else
    skip "direct IRIS (58000) — licensed edition has no private web server (PWS)"
fi

# CUSTOMIZE: add app-specific assertions here (e.g. fetch an OIDC discovery doc
# and grep for issuer/token_endpoint/jwks_uri, or a FHIR metadata statement).

echo
if [ "$SKIP" -gt 0 ]; then
    # Name the active toggles so a skip count is never mistaken for a silent gap.
    note=""
    [ "$GATEWAY" = 0 ]   && note="IRIS-only mode"
    [ "$COMMUNITY" = 0 ] && note="${note:+$note; }licensed edition (no PWS)"
    echo "RESULT: $PASS passed, $FAIL failed, $SKIP skipped (${note})"
else
    echo "RESULT: $PASS passed, $FAIL failed"
fi
[ "$FAIL" -eq 0 ]
