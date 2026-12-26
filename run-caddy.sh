#!/bin/sh
set -eu
case "${GOOGLE_AUTHORIZATION_STACKHUB_HOST:-}" in
  ''|*[!a-zA-Z0-9.-]*|.*|*.)
    echo 'Set GOOGLE_AUTHORIZATION_STACKHUB_HOST to a DNS hostname' >&2
    exit 1 ;;
esac
case "${GOOGLE_AUTHORIZATION_PROFILE:-legacy}" in
  legacy|gmail-api|gmail-imap) ;;
  *) echo 'Set a supported Gmail authorization profile' >&2; exit 1 ;;
esac
exec caddy run --config /etc/caddy/Caddyfile --adapter caddyfile
