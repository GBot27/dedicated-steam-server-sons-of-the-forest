#!/bin/bash
set -euo pipefail

# ── Paths ────────────────────────────────────────────────
STEAMCMD="/opt/steamcmd/steamcmd.sh"
INSTALL_DIR="/opt/sonsoftheforest"
WINEPREFIX_DIR="/home/steam/.wine"
APPDATA_SAVES="$WINEPREFIX_DIR/drive_c/users/steam/AppData/LocalLow/Endnight/SonsOfTheForestDS"
CONFIG_TEMPLATE="/data/config/dedicatedserver.cfg"
CONFIG_DEST="$APPDATA_SAVES/dedicatedserver.cfg"

# ── Env var defaults ─────────────────────────────────────
export SERVER_NAME="${SERVER_NAME:-Sons of the Forest Server}"
export SERVER_PASSWORD="${SERVER_PASSWORD:-}"
export STEAM_TOKEN="${STEAM_TOKEN:-}"
export MAX_PLAYERS="${MAX_PLAYERS:-8}"
export SAVE_SLOT="${SAVE_SLOT:-1}"
export GAME_MODE="${GAME_MODE:-Normal}"
export GAME_SETTING="${GAME_SETTING:-Normal}"
export AUTO_SAVE_INTERVAL="${AUTO_SAVE_INTERVAL:-300}"

# ── Wine env ─────────────────────────────────────────────
export WINEPREFIX="$WINEPREFIX_DIR"
export WINEDEBUG="-all"
export WINEDLLOVERRIDES="mscoree,mshtml=;iphlpapi=b"

# ── Virtual display (Wine sometimes needs it) ────────────
mkdir -p /tmp/.X11-unix
chmod 1777 /tmp/.X11-unix
Xvfb :99 -screen 0 1024x768x16 &
export DISPLAY=:99

# ── Update game ──────────────────────────────────────────
echo "[SOTF] Checking for updates..."
$STEAMCMD \
    +force_install_dir "$INSTALL_DIR" \
    +login anonymous \
    +app_update 2465200 validate \
    +quit

# ── Init Wine prefix ─────────────────────────────────────
echo "[SOTF] Initialising Wine prefix..."
wineboot --init 2>/dev/null || true
sleep 3

# ── Apply config (env vars substituted into template) ────
apply_config() {
    if [ ! -f "$CONFIG_TEMPLATE" ]; then
        echo "[SOTF] WARNING: No config template at $CONFIG_TEMPLATE, server will use defaults."
        return
    fi
    mkdir -p "$APPDATA_SAVES"
    envsubst < "$CONFIG_TEMPLATE" > "$CONFIG_DEST"
}

echo "[SOTF] Applying config..."
apply_config

# ── Link saves volume ────────────────────────────────────
mkdir -p "$APPDATA_SAVES/Saves"
if [ ! -L "$APPDATA_SAVES/Saves" ] && [ -d "/data/saves" ]; then
    rm -rf "$APPDATA_SAVES/Saves"
    ln -s /data/saves "$APPDATA_SAVES/Saves"
fi

# ── Start server (loop so self-test init restarts don't re-run SteamCMD) ────
echo "[SOTF] Starting server..."
cd "$INSTALL_DIR"
while true; do
    # Re-apply config each restart so the game can't permanently overwrite our settings
    apply_config
    wine SonsOfTheForestDS.exe >> /data/logs/server.log 2>&1 || true
    echo "[SOTF] Server exited, restarting in 5s..."
    sleep 5
done
