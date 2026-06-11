#!/usr/bin/env bash
#
# helpers.sh — render Asterisk config on container start.
# Invoked from zerops.yaml `run.initCommands` (runs as the zerops user; uses
# sudo only for privileged file ops, so service env vars stay visible).
#
# Order:
#   1. ensure runtime dirs (/run is tmpfs, wiped each container cycle)
#   2. lay down the repo's default /etc/asterisk/*.conf
#   3. override any file whose matching env var is set (paste a whole .conf
#      into the env in the Zerops GUI + restart — no redeploy needed)
#
set -euo pipefail

CONF_SRC="/var/www/etc/asterisk"
CONF_DST="/etc/asterisk"

# 1) runtime dirs
sudo mkdir -p /run/asterisk /var/log/asterisk /var/spool/asterisk /var/lib/asterisk

# 2) repo defaults
sudo cp "$CONF_SRC"/*.conf "$CONF_DST"/

# 3) optional per-file env overrides
render() {
  local var="$1" dst="$2" val="${!1:-}"
  if [ -n "$val" ]; then
    printf '%s' "$val" | sudo tee "$CONF_DST/$dst" >/dev/null
    echo "helpers: applied \$$var -> $dst"
  fi
}

render PJSIP_CONF      pjsip.conf
render EXTENSIONS_CONF extensions.conf
render HTTP_CONF       http.conf
render RTP_CONF        rtp.conf
render LOGGER_CONF     logger.conf

echo "helpers: config ready"
