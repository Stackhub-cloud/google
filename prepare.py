#!/usr/bin/env python3
"""Generate the mountable block from its Caddyfile (no custom image)."""

import argparse
import base64
import hashlib
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parent
IMAGE = "caddy:2"
BOOTSTRAP = r"""case "\$GOOGLE_AUTHORIZATION_STACKHUB_HOST" in
  ''|*[!a-zA-Z0-9.-]*|.*|*.) echo 'Set GOOGLE_AUTHORIZATION_STACKHUB_HOST to a DNS hostname' >&2; exit 1 ;;
esac
printf '%s' "\$GOOGLE_AUTHORIZATION_CADDYFILE" | base64 -d | exec caddy run --config /dev/stdin --adapter caddyfile"""


def manifest():
    return {
        "version": 1,
        "type": "component",
        "name": "google-authorization",
        "path": "/",
        "hash": hashlib.md5(f"/{IMAGE}".encode()).hexdigest(),
        "rank": 1,
        "image": {"name": IMAGE},
        "command": ["/bin/sh"],
        "args": ["-ec", BOOTSTRAP],
        "env": [
            {"key": "com.microstacks.block.bind", "value": "true"},
            {"key": "GOOGLE_AUTHORIZATION_STACKHUB_HOST", "value": "stackhub-oauth.onrender.com"},
            {
                "key": "GOOGLE_AUTHORIZATION_CADDYFILE",
                "value": base64.b64encode((ROOT / "Caddyfile").read_bytes()).decode("ascii"),
            },
        ],
        "endpoints": [{"port": 8787, "virtual": 80, "protocol": "tcp"}],
        "mode": "relative",
        "health": {"disabled": True},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Check the committed block is current")
    args = parser.parse_args()
    generated = json.dumps(manifest(), indent=2) + "\n"
    if args.check:
        if not (ROOT / ".block").exists() or (ROOT / ".block").read_text() != generated:
            parser.error(".block is out of date; run python3 prepare.py")
    else:
        (ROOT / ".block").write_text(generated)


if __name__ == "__main__":
    main()
