#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
python3 prepare.py --check
product=${1:-inbox}
profile=${2:-legacy}
case "$product" in
	inbox) entry=/api/google/linking/auth-url ;;
	damail) entry=/api/oauth/google/start ;;
	*) exit 2 ;;
esac
case "$profile" in
	legacy) upstream="/api/$product/gmail" ;;
	gmail-api|gmail-imap) upstream="/api/mail/$profile" ;;
	*) exit 2 ;;
esac

fixture='
:18787 {
	route {
		@attempts {
			method POST
			path /api/inbox/gmail/v1/google/attempts
			header Authorization "Bearer fixture-installation"
			not header Cookie *
		}
		respond @attempts ATTEMPT_OK 201
		@status {
			method GET
			path /api/inbox/gmail/v1/google/attempts/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
		}
		respond @status STATUS_OK
		@token {
			method POST
			path /api/inbox/gmail/v1/google/token
			not query leak=1
			not header Cookie *
		}
		respond @token TOKEN_OK
		redir /api/inbox/gmail/v1/google/attempts/rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr /unexpected 303
		respond 404
	}
}'
fixture=$(printf '%s\n' "$fixture" | sed "s@/api/inbox/gmail@$upstream@g")
config=$(sed 's@https://{\$GOOGLE_AUTHORIZATION_STACKHUB_HOST}@http://127.0.0.1:18787@' Caddyfile)

cid=$(docker create --entrypoint /bin/sh -e "GOOGLE_AUTHORIZATION_PRODUCT=$product" -e "GOOGLE_AUTHORIZATION_PROFILE=$profile" -e "ENTRY=$entry" -e "CONFIG=$config
$fixture" caddy:2 -ec '
	printf "%s\n" "$CONFIG" >/tmp/GoogleAuthorization.Caddyfile
	caddy run --config /tmp/GoogleAuthorization.Caddyfile --adapter caddyfile >/tmp/caddy.log 2>&1 &
	pid=$!
	trap "kill $pid 2>/dev/null || true" EXIT
	for i in 1 2 3 4 5; do
		if nc -z -w 1 127.0.0.1 8787; then break; fi
		sleep 1
	done
	request() {
		{
			printf "%s %s HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n" "$1" "$2"
			printf "Cookie: fixture=private\r\nAuthorization: Bearer fixture-installation\r\n"
			if [ "$1" = POST ]; then
				printf "Content-Type: %s\r\nContent-Length: 2\r\n\r\n{}" "$3"
			else
				printf "\r\n"
			fi
			sleep 0.2
		} | nc -w 4 127.0.0.1 8787 | tr -d "\r"
	}
	check() {
		response=$(request "$1" "$2" "$3")
		printf "%s %s: " "$1" "$2"
		printf "%s\n" "$response" | grep -m 1 -Fx "$4" ||
			{ printf "%s\n" "$response"; cat /tmp/caddy.log; exit 1; }
	}
	check GET /google "" "Location: $ENTRY?via=stack"
	check GET / "" "Location: $ENTRY?via=stack"
	check GET "/google?launch=fixture" "" "Location: $ENTRY?via=stack&launch=fixture"
	check GET /google/token "" "HTTP/1.1 404 Not Found"
	check POST /google/token application/json "HTTP/1.1 404 Not Found"
	check POST /google/token?leak=1 application/x-www-form-urlencoded TOKEN_OK
	check POST /token application/x-www-form-urlencoded TOKEN_OK
	check POST /google/attempts application/json ATTEMPT_OK
	check GET /google/attempts/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa "" STATUS_OK
	check GET /google/attempts/rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr "" "HTTP/1.1 502 Bad Gateway"
	check GET /google/unrelated "" "HTTP/1.1 404 Not Found"
')
trap 'docker rm -f "$cid" >/dev/null' EXIT
docker start "$cid" >/dev/null
rc=$(docker wait "$cid")
docker logs "$cid"
test "$rc" = 0
