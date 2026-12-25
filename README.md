# Google Authorization

The component serves Inbox by default. Set
`GOOGLE_AUTHORIZATION_PRODUCT=damail` when mounting it under DaMail.
DaMail uses a separate StackHub grant store and private token route, while
both applications use the same public Gmail consent callback.

A mountable Microstacks component for Inbox's Gmail authorization. It runs on
the stock Caddy image. StackHub and WorkOS still handle Google consent,
credential storage, and refresh; Inbox still owns the mailbox and its session.

## Mount contract

This stack is designed to be mounted, not exposed as a standalone deployment.
The root gateway is runnable so Stack can link it as a component. From the directory containing a local
Inbox block stack named `inbox` and this checkout:

```sh
stack mount ./google-authorization inbox/google
```

| Method | Path | Caller |
| --- | --- | --- |
| GET | `/google` | Browser: start linking through Inbox's signed-state adapter |
| POST | `/google/token` | Inbox server: exchange a code or refresh a mailbox handle |
| POST | `/google/attempts` | Optional private relay for creating a StackHub attempt |
| GET | `/google/attempts/:id` | Optional private relay for reading an attempt's status |
| GET | `/google/health` | Private health check |

The component accepts both relative and absolute Stack mounts. Expose only
`GET /google` to the browser; configure the remaining routes on the private
mount. The browser route redirects to Inbox on the same origin so Inbox can
mint its signed state and keep its callback ownership checks.

Set `INBOX_GMAIL_TOKEN_URL=http://127.0.0.1/google/token` in Inbox once the private
mount is available on port 80. Include the actual port if the mount uses another
port. When generating the Inbox preview, pass the same value with
`--gmail-token-url` so the Inbox gateway leaves `/google` to the mount. The
component forwards token requests to StackHub's existing Inbox
WorkOS Pipes endpoint. It passes through the installation credential, PKCE
verifier, and mailbox handle; it does not store them. No Google or WorkOS
secrets go in this stack.

`GOOGLE_AUTHORIZATION_STACKHUB_HOST` is an HTTPS upstream hostname, not a URL.
The preview defaults to `stackhub-oauth.onrender.com`. Use the same StackHub
host configured in Inbox. Google's registered callback does not change.

## Check the block

```sh
python3 prepare.py --check
sh tests/smoke.sh
```

Regenerate the mountable manifests with `python3 prepare.py` after editing the
Caddyfile. The smoke test uses disposable Docker containers, with no live OAuth
credentials and no published ports. The Inbox preview workflow builds the
`Dockerfile` for AMD64 and ARM64 to publish a preconfigured image.
