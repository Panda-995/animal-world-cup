# Docker deployment

Animal Cup needs two runtime services for the full feature set:

- Next.js web app on port `13000`
- LAN WebSocket relay on port `13001`

The Docker setup runs both in one container through `script/docker-start.mjs`.

This Dockerized version is based on the original open-source project
[NeoXu954/animal-world-cup](https://github.com/NeoXu954/animal-world-cup).
The published multi-architecture image tag is:

```text
ghcr.io/panda-995/animal-world-cup:latest
```

## Quick start

```bash
docker compose up -d
```

Or pull the published image directly:

```bash
docker pull ghcr.io/panda-995/animal-world-cup:latest
```

Open:

```text
http://localhost:13000
```

For LAN multiplayer, open the lobby from a LAN-reachable address, for example:

```text
http://192.168.1.50:13000
```

Phones must be on the same network and able to reach both ports `13000` and
`13001`.

## Docker Desktop or bridge networking

The default `docker-compose.yml` publishes:

```text
13000 -> web app
13001 -> LAN relay
```

The published image is built for LAN relay port `13001`. Keep `LAN_PORT` at the
default value when using `ghcr.io/panda-995/animal-world-cup:latest`.

If you need a different relay port inside the container, build and tag a custom
image with `NEXT_PUBLIC_LAN_PORT` set to that value, set `LAN_PORT` to the same
value, then update the compose image name:

```bash
docker build --build-arg NEXT_PUBLIC_LAN_PORT=13002 \
  -t your-registry/animal-world-cup:lan-13002 .
```

If the lobby QR code shows an unreachable container IP, create a local `.env`
from `docker.env.example` and set:

```env
LAN_PUBLIC_HOST=192.168.1.50
```

Use the Docker host's LAN IP.

## Linux host networking

On a Linux server, host networking gives the LAN relay the same network view as
the host machine:

```bash
docker compose -f docker-compose.linux-host.yml up -d
```

This is the preferred mode for local multiplayer on a LAN.

## Optional environment variables

```env
APP_PORT=13000
LAN_PORT=13001
LAN_PUBLIC_HOST=
LAN_PUBLIC_WEB_PORT=13000
LAN_PUBLIC_SCHEME=http
REACTUS_BASE_URL=
PROJECT_ID=
ENABLE_LAN_RELAY=true
```

Keep `ENABLE_LAN_RELAY=true` for complete phone-controller functionality.

## HTTPS / reverse proxy note

The browser uses `ws://` on HTTP pages and `wss://` on HTTPS pages. If the app is
served behind HTTPS, proxy WebSocket traffic for the LAN relay as well, or pass a
debug override through the URL:

```text
/lobby?...&lanWs=wss://example.com:13001
```
