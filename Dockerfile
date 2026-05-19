FROM debian:bookworm-slim

LABEL maintainer="you"
LABEL description="Sons of the Forest Dedicated Server"

# --- System deps + WineHQ stable (Wine 9.x) ---
RUN dpkg --add-architecture i386 && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
        wget \
        curl \
        ca-certificates \
        gnupg2 \
        xvfb \
        gettext-base \
        libsdl2-2.0-0 \
        lib32gcc-s1 \
        lib32stdc++6 \
    && mkdir -p /etc/apt/keyrings \
    && wget -qO /etc/apt/keyrings/winehq-archive.key \
        https://dl.winehq.org/wine-builds/winehq.key \
    && echo "deb [arch=amd64,i386 signed-by=/etc/apt/keyrings/winehq-archive.key] \
        https://dl.winehq.org/wine-builds/debian/ bookworm main" \
        > /etc/apt/sources.list.d/winehq.list \
    && apt-get update \
    && apt-get install -y --install-recommends winehq-stable \
    && rm -rf /var/lib/apt/lists/*

# --- Non-root user ---
RUN useradd -m -u 1000 -s /bin/bash steam && \
    mkdir -p /home/steam/.wine && \
    chown -R steam:steam /home/steam/.wine

# --- SteamCMD ---
RUN mkdir -p /opt/steamcmd && \
    wget -q -O /tmp/steamcmd.tar.gz \
        https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz && \
    tar -xzf /tmp/steamcmd.tar.gz -C /opt/steamcmd && \
    rm /tmp/steamcmd.tar.gz && \
    chown -R steam:steam /opt/steamcmd

# --- Directories ---
RUN mkdir -p /opt/sonsoftheforest /data/saves /data/config /data/logs && \
    chown -R steam:steam /opt/sonsoftheforest /data

# --- Entrypoint ---
COPY --chown=steam:steam entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

USER steam
WORKDIR /opt/sonsoftheforest

# SteamCMD initial run to accept license
RUN /opt/steamcmd/steamcmd.sh +quit

EXPOSE 8766/udp 27016/udp 9700/udp

ENTRYPOINT ["/entrypoint.sh"]
