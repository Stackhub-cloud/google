#!/bin/sh
set -eu
case "${GOOGLE_AUTHORIZATION_STACKHUB_HOST:-}" in
  ''|*[!a-zA-Z0-9.-]*|.*|*.)
    echo 'Set GOOGLE_AUTHORIZATION_STACKHUB_HOST to a DNS hostname' >&2
    exit 1 ;;
esac
exec caddy run --config /etc/caddy/Caddyfile --adapter caddyfile
