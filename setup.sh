#!/bin/sh
# One-time setup: creates data dirs, a CLIProxyAPI config with fresh random keys, and .env.
set -e
cd "$(dirname "$0")"
[ -f vpn/client.ovpn ] || { echo "Put your OpenVPN profile at vpn/client.ovpn first (see vpn/client.ovpn.example)." >&2; exit 1; }
[ ! -e data/config.yaml ] || { echo "data/config.yaml exists; remove it to regenerate." >&2; exit 1; }
mkdir -p data/auth data/plugins data/keeper
API_KEY="sk-$(openssl rand -hex 24)"
MANAGEMENT_KEY="mk-$(openssl rand -hex 20)"
KEEPER_PASSWORD="kp-$(openssl rand -hex 16)"
curl -fsSL https://raw.githubusercontent.com/router-for-me/CLIProxyAPI/main/config.example.yaml -o data/config.yaml
sed -i -e "s|^    - \"your-api-key-1\"|    - \"$API_KEY\"|" -e '/^    - "your-api-key-[23]"/d' data/config.yaml
sed -i "/^management:/,/^  secret-key:/{s|allow-remote: false|allow-remote: true|;s|secret-key: \"\"|secret-key: \"$MANAGEMENT_KEY\"|}" data/config.yaml
sed -i 's|^    usage-statistics-enabled: false|    usage-statistics-enabled: true|' data/config.yaml  # Keeper reads these stats
# upstream layout changed? fail instead of starting with the placeholder keys
grep -q "$API_KEY" data/config.yaml && grep -q "$MANAGEMENT_KEY" data/config.yaml \
    && grep -q '^    usage-statistics-enabled: true' data/config.yaml \
    || { rm data/config.yaml; echo "Could not set keys in upstream config.example.yaml; edit by hand." >&2; exit 1; }
printf 'API_KEY=%s\nMANAGEMENT_KEY=%s\nKEEPER_PASSWORD=%s\n' "$API_KEY" "$MANAGEMENT_KEY" "$KEEPER_PASSWORD" > .env
chmod 600 .env vpn/client.ovpn
echo "Done. Start with: docker compose up -d --build   (keys are in .env)"
