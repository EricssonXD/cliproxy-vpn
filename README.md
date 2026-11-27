# cliproxy-vpn

[CLIProxyAPI](https://help.router-for.me/) in Docker, running entirely inside an OpenVPN tunnel with a kill switch.

- `vpn`: Alpine + OpenVPN. iptables drops everything except tunnel traffic and the VPN handshake, so nothing leaks if the tunnel drops.
- `cliproxy`: shares the `vpn` container's network (`network_mode: service:vpn`) and only starts once the tunnel is healthy.
- `keeper`: [CPA Usage Keeper](https://github.com/Willxup/cpa-usage-keeper), also inside the VPN network (its quota/pricing calls use the tunnel too).
- `caddy`: publishes `127.0.0.1:8317` and serves everything on **one origin**: CPA API + management panel at `/`, Keeper at `/keeper/`.

## Setup

```sh
cp /path/to/your.ovpn vpn/client.ovpn   # see vpn/client.ovpn.example for requirements
./setup.sh                              # generates data/config.yaml + .env with fresh random keys
docker compose up -d --build
```

Needs Docker with Compose, `curl` and `openssl`. Enable Docker at boot (`sudo systemctl enable docker`) so the stack comes back after a reboot.

## Use

- API: `http://127.0.0.1:8317`, header `Authorization: Bearer <API_KEY from .env>`
- Management panel: `http://127.0.0.1:8317/management.html`, key = `MANAGEMENT_KEY` from `.env`
- Keeper: `http://127.0.0.1:8317/keeper/`, password = `KEEPER_PASSWORD` from `.env`
- Logs: `docker compose logs -f`

### Provider login

The OAuth callback ports (54545 Claude, 1455 Codex, 8085 Gemini, 51121 Antigravity) are published on localhost and opened in the kill switch:

```sh
docker compose run --rm cliproxy ./CLIProxyAPI -claude-login -no-browser
```

Open the printed URL in your browser. Ignore the "use an SSH tunnel" banner. Tokens are stored in `data/auth/`.

### Reach it from your tailnet

```sh
sudo tailscale serve --bg --tcp 8317 tcp://127.0.0.1:8317
```

### Keeper inside the management panel

Same origin (panel and `/keeper/` share host and port) is what makes Keeper's embedded login work; cross-origin iframes can be blocked by third-party-cookie rules. To embed it:

1. In the panel's plugin store install the **Keeper** plugin (stored in `data/plugins/`).
2. Set `keeper_url` for it in `data/config.yaml` to the exact origin you open the panel with, plus `/keeper/`, e.g. `http://127.0.0.1:8317/keeper/` or `http://<host>.<tailnet>.ts.net:8317/keeper/`. `localhost` and `127.0.0.1` count as different origins.

`setup.sh` enables `observability.usage.usage-statistics-enabled`, which Keeper needs.

## Secrets

`.env`, `data/` (config, OAuth tokens) and `vpn/*.ovpn` are gitignored. Never commit them.

## Limits

- `remote` in the `.ovpn` must be an IP, not a hostname.
- `management.allow-remote` is set to `true` (needed behind Docker's port-forward); the management key is the only protection for it.
