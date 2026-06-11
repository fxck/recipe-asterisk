# recipe-asterisk

Run the [Asterisk](https://www.asterisk.org) PBX / SIP server on [Zerops](https://zerops.io).

Asterisk 20 on an Ubuntu 24.04 container (simple mode, platform-supervised). Ships
a minimal working config — one demo SIP endpoint, an echo-test extension, the
built-in HTTP/WebSocket interface — and makes every config file overridable from
environment variables (change config with a **restart, no redeploy**).

## Deploy

Import into a new Zerops project — GUI: *Add a new project → Import a project*, paste
[`import.yml`](import.yml); or CLI:

```bash
zcli project project-import import.yml
```

Zerops clones this repo, builds per [`zerops.yaml`](zerops.yaml) (installs Asterisk
via `apt` in the cached runtime-prepare phase) and starts the daemon.

## What's inside

| File | Purpose |
|---|---|
| `zerops.yaml` | Build/run lifecycle. `run.start: sudo /usr/sbin/asterisk -f` (foreground, supervised). |
| `utils/helpers.sh` | Runs on each container start: ensures runtime dirs, lays down repo config, applies env overrides. |
| `etc/asterisk/pjsip.conf` | UDP transports (IPv4 **and** IPv6), a WebSocket transport, demo endpoint `1001`. |
| `etc/asterisk/extensions.conf` | Dialplan: dial `1001`, or `600` for an echo test. |
| `etc/asterisk/http.conf` | Built-in HTTP/WS on `:8088` (ARI, WebRTC, status page). |
| `etc/asterisk/rtp.conf` | RTP media port range (10000–10099). |
| `etc/asterisk/logger.conf` | Logs to stdout so `zerops_logs` / GUI capture them. |

## Configure via env (restart, not redeploy)

Each config file has a matching service env var. Set it (Zerops GUI → service →
*Environment variables*, or `zcli`) to a full config file body and **restart** —
`helpers.sh` writes it over the repo default. Leave unset to keep the default.

| Env var | Overrides |
|---|---|
| `PJSIP_CONF` | `pjsip.conf` |
| `EXTENSIONS_CONF` | `extensions.conf` |
| `HTTP_CONF` | `http.conf` |
| `RTP_CONF` | `rtp.conf` |
| `LOGGER_CONF` | `logger.conf` |

Put SIP credentials here (as secret envs) rather than committing them.

## Network reality — important

Zerops' **free** public access (shared IPv4 + the L7 balancer + `*.zerops.app`
subdomain) is **HTTP/HTTPS only**. SIP signalling (UDP 5060) and RTP media (UDP)
**cannot** go through it. Out of the box this recipe is reachable on the project's
private network and exposes only the HTTP/WS interface on the free subdomain.

To take real calls you need public **UDP**, via Zerops *Direct Port Access* (a GUI
toggle on the service → *Subdomain, domain & IP access*), which needs a public IP:

- **IPv6** — free, per project, all protocols. Works if your phones/softphones and
  SIP trunk are IPv6-capable (many trunk providers are still IPv4-only).
- **Dedicated IPv4** — $3/30 days, all protocols. Needed for broad interop and most
  SIP trunks.

Then set `external_signaling_address` / `external_media_address` in `pjsip.conf`
(commented placeholders are included) to your public IP, and open UDP 5060 + the
RTP range on the public IP.

## Test it

1. **Echo test (proves the PBX works):** point a free softphone
   ([Linphone](https://www.linphone.org), Zoiper, MicroSIP) at the server as user
   `1001`, then dial `600` — you hear your own audio looped back.
   - No public IP? Connect to the project over the Zerops **VPN** (`zcli vpn up`)
     and register against the internal address — fully free, no exposure.
   - Public? Enable Direct Port Access (above) and register over the public IP.
2. **Real phone number (PSTN):** add a **SIP trunk** (Twilio, Telnyx, voip.ms, …),
   buy a DID, point it at this Asterisk. Trunks are usually IPv4-only → use the
   dedicated IPv4.

> Change the demo SIP password in `pjsip.conf` (or via `PJSIP_CONF`) before exposing
> SIP publicly.
