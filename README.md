# Sons of the Forest — Docker Dedicated Server

A self-hosted dedicated server for **Sons of the Forest** running in Docker on Linux. It uses Wine64 to run the Windows game executable and SteamCMD to download/update game files automatically on every start.

## Requirements

- Docker Engine 24+
- Docker Compose v2
- ~15 GB free disk space (game files)
- A [Steam Game Server Login Token (GSLT)](#steam-gslt-token)

## Quick Start

```bash
# 1. Clone the repo
git clone <repo-url> sotf-server && cd sotf-server

# 2. Create your .env from the example and fill in your values
cp .env.example .env
nano .env

# 3. Build the image (first build takes a few minutes — downloads Wine + SteamCMD)
docker compose build

# 4. Start the server
docker compose up -d

# 5. Watch logs
docker compose logs -f sonsoftheforest
```

The server will download the latest game files on first boot (~10 GB). Subsequent starts skip re-downloading unless an update is available.

## Configuration

All sensitive and gameplay settings are controlled via environment variables in your `.env` file.

| Variable | Default | Description |
|---|---|---|
| `SERVER_NAME` | `Sons of the Forest Server` | Name shown in the server browser |
| `SERVER_PASSWORD` | _(empty)_ | Password to join the server (leave empty for public) |
| `STEAM_TOKEN` | — | **Required** Steam GSLT token (see below) |
| `MAX_PLAYERS` | `8` | Maximum concurrent players |
| `SAVE_SLOT` | `1` | Save slot number (1–?) |
| `GAME_MODE` | `Normal` | `Normal` / `Hard` / `HardSurvival` / `Peaceful` |
| `GAME_SETTING` | `Normal` | `Normal` / `Hard` / `HardSurvival` / `Peaceful` |
| `AUTO_SAVE_INTERVAL` | `300` | Autosave interval in seconds |

Non-sensitive defaults (ports, save mode, etc.) are set directly in `config/dedicatedserver.cfg` — edit that file to change them. The entrypoint substitutes env vars into the template at every startup, so changes to `.env` take effect on the next `docker compose restart`.

## Steam GSLT Token

A Game Server Login Token is required for your server to appear in the public server browser (and recommended even for private servers).

1. Go to <https://steamcommunity.com/dev/managegameservers>
2. Set **App ID** to `1326470` (Sons of the Forest)
3. Create the token and paste it into `STEAM_TOKEN` in your `.env`

Tokens are tied to your Steam account. If the token is revoked you must generate a new one.

## Network Ports

All ports are **UDP**. Open them in your firewall/router:

| Port | Purpose |
|---|---|
| `8766` | Game traffic |
| `27016` | Steam query |
| `9700` | Blob sync |

## Volume Layout

| Path on host | Mounted at | Purpose |
|---|---|---|
| `./config/` | `/data/config` (read-only) | Config template |
| `./saves/` | `/data/saves` | Persistent save files |
| `./logs/` | `/data/logs` | Server logs |
| `gamefiles` (named) | `/opt/sonsoftheforest` | Game installation |
| `steamcmd_cache` (named) | `/opt/steamcmd` | SteamCMD cache |
| `wineprefix` (named) | `/home/steam/.wine` | Wine prefix |

## Common Operations

```bash
# Rebuild after Dockerfile or entrypoint.sh changes
docker compose up -d --build

# Restart without rebuild (picks up .env / config changes)
docker compose restart sonsoftheforest

# Stop the server
docker compose down

# Tail live logs
docker compose logs -f sonsoftheforest

# Open a shell inside the running container
docker exec -it sonsoftheforest bash
```

## Updating the Game

The entrypoint runs `steamcmd +app_update 2465200 validate` on every start, so the game updates automatically whenever you restart the container. To force an update without waiting for a crash:

```bash
docker compose restart sonsoftheforest
```

## Resource Limits

Defaults in `docker-compose.yml`:

| Limit | Value |
|---|---|
| CPU | 4 cores |
| Memory (max) | 12 GB |
| Memory (reserved) | 2 GB |

Adjust `cpus` and `memory` under `deploy.resources` to match your host.

## Security

- Container runs as non-root user `steam` (UID 1000)
- All Linux capabilities dropped except `SETUID` / `SETGID`
- `no-new-privileges` is enforced
- `.env` is gitignored — never commit it

## Troubleshooting

**Server doesn't appear in browser**
Verify your GSLT token is valid and that UDP ports 8766, 27016, and 9700 are reachable from the internet.

**Wine crashes on startup**
The Wine prefix initialises on first boot. Let it complete — check `docker compose logs -f` and wait for `[SOTF] Starting server...` before assuming a failure.

**"App update aborted, update running" from SteamCMD**
Another SteamCMD process is running. Wait a moment and restart.

**Log file location**
`./logs/server.log` on the host, or `/data/logs/server.log` inside the container.
