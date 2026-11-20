# Upgrading UMH Core

The stack pins UMH Core with `UMH_VERSION` in `.env` (default in `docker-compose.yaml`). Release notes: [GitHub releases](https://github.com/united-manufacturing-hub/united-manufacturing-hub/releases).

```bash
# back up config first, see ssh-config-updates.md
sed -i 's/^UMH_VERSION=.*/UMH_VERSION=v0.45.3/' .env
docker compose pull umh && docker compose up -d umh
```

Then run the runtime proof from [config-integrity.md](config-integrity.md).

## v0.44.15 to v0.45.3: what can break

Checked against the release notes on 2026-11-20. The examples in this repo are stand-alone `dataFlow` entries and are not affected by the bridge changes, but your own bridges may be.

| Since | Change | Who is affected |
|-------|--------|-----------------|
| v0.45.0 | A bridge's write flow may only subscribe to topics beneath its own location, and each topic must name one existing data contract (`_raw`, `_historian` or one under `dataContracts:`). Offending write flows stop writing after the upgrade; the bridge status names the topics. `BYPASS_WRITE_FLOW_VALIDATION=true` keeps them running while you migrate. | Bridges with write flows, for example a historian bridge collecting other sites |
| v0.45.0 | `NMAP_BACKEND` is ignored. | Remove it from your environment |
| v0.44.46 | CPU health now decides "degraded" instead of a 70% usage rule; new bridges wait while CPU is unhealthy. `USE_FSMV2_CPU=false` restores the old rule. | Busy or small hosts |
| v0.44.44 | `USE_GATEKEEPER` and the `useGatekeeper` key are ignored. A bridge variable named `historian` is ignored. | Old configs |
| v0.44.43 | A config without `agent.enableResourceLimitBlocking` counts as `true`; instances from before v0.43.12 often have `false` and now show degraded. Bridges start only once CPU, memory and disk are proven healthy. | Hand-written `config.yaml`, older instances |
| v0.44.42 | `ALLOW_INSECURE_TLS` has no effect. Behind a TLS-intercepting proxy, mount the corporate CA instead (see `docs/networking.md`). | Corporate networks |
| v0.44.42 | `USE_FSMV2_TRANSPORT` and `USE_FSMV2_MEMORY_CLEANUP` are always on. | Remove them |
| v0.44.34 | New instances keep 7 days of raw messages by default. Disk use scales with message rate (roughly 40 to 55 GB for `umh.messages` at 700 msg/s). Existing instances keep their setting. | Fresh installs on small disks |
| v0.44.23 | Bridge write flow schema moved to structured fields (`source.topics`, `destination.*`). Older write flows must be re-created in the Console. | Bridges with write flows |
| v0.44.20 | Automatic `config.yaml` backups to `/data/config-backups/` are on by default (100 versions). | Everyone, helpful |

Not verified here: a full boot of this stack on v0.45.3 with the example flows running.
