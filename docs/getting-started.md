# Get started

## Quick Start

```bash
git clone https://github.com/SheetMetalConnect/umh-core-stack.git
cd umh-core-stack

cp .env.example .env
# Edit .env — paste your AUTH_TOKEN from https://management.umh.app

docker compose up -d
docker compose ps
```

Or let the setup script do it: `tools/setup.sh` checks Docker, writes `.env` with random passwords, asks for your `AUTH_TOKEN` and starts everything.

### Set up with Claude Code (or any AI coding agent)

Paste this into Claude Code:

```text
Set up https://github.com/SheetMetalConnect/umh-core-stack on this machine. Follow the "First-time setup" section in its AGENTS.md.
```

The agent clones the repo, checks Docker, has you enter your `AUTH_TOKEN` in your own terminal, starts the stack and connects two documentation MCP servers: [UMH docs](https://docs.umh.app/~gitbook/mcp) and [Redpanda docs](https://docs.redpanda.com/mcp) for Bloblang. After that, five specialist agents are available in the repo:

| Agent | Does |
|-------|------|
| `umh-operator` | Finds the first hop where a message stops, read-only |
| `umh-flow` | Writes and tests dataflows, bridges and Bloblang mappings |
| `umh-historian` | TimescaleDB queries, grants and migrations |
| `umh-grafana` | Dashboards built on real queries |
| `umh-nodered` | Node-RED integration lanes |

UMH Core runs from one file, `/data/config.yaml`, and applies valid edits within seconds, so you or your agent can manage it over SSH without the web interface. See [docs/agents/ssh-config-updates.md](agents/ssh-config-updates.md). Agent rules: [AGENTS.md](../AGENTS.md). Machine-readable index: [llms.txt](../llms.txt).

## What's Included

| Service | Port | Purpose |
|---------|------|---------|
| **UMH Core** | (internal) | Industrial data hub with embedded Redpanda |
| **TimescaleDB** | 5432 | Time-series database (PostgreSQL 17) |
| **Grafana** | 3000 | Dashboards and visualization |
| **HiveMQ CE** | 1883 | Local MQTT broker |
| **Node-RED** | 1880 | Flow-based data integration |
| **Portainer** | 9000 | Container management UI |
| **NGINX** | 80/443 | Reverse proxy |

Default credentials are `admin` / `changeme` (Grafana) and `postgres` / `changeme` (TimescaleDB). Change these before production use.

## Deploy the Historian

Data does **not** persist to TimescaleDB automatically. You need a DataFlow:

1. Open [Management Console](https://management.umh.app) -> your instance -> Data Flows -> Stand-alone
2. Click **Add**, paste the contents of `examples/databridges/flows/historian.yaml`
3. Deploy

## Demo Data (Optional)

See data flowing end-to-end with the [MetalFab UNS Simulator](https://github.com/SheetMetalConnect/uns-mqtt-simulator):

```bash
docker compose -f docker-compose.yaml -f examples/simulator/docker-compose.simulator.yaml up -d
```

Simulator -> HiveMQ -> UMH Core -> historian -> TimescaleDB -> Grafana.

## Directory Structure

```
.
├── docker-compose.yaml             # Full stack definition
├── .env.example                    # Environment template (start here)
├── nginx.conf                      # Reverse proxy config
├── configs/
│   ├── nodered/settings.js         # Node-RED settings
│   ├── grafana/provisioning/       # Datasources + starter dashboards
│   └── timescaledb-init/           # Historian schema (runs on first boot)
├── examples/
│   ├── databridges/flows/          # DataFlow templates (historian, ERP, bridges)
│   ├── databridges/sql/            # ERP schema extensions
│   ├── simulator/                  # MetalFab simulator overlay
│   ├── historian/                  # Reference historian overlay
│   └── mcp/                        # Standalone MCP server overlay
└── docs/
    ├── operations.md               # Quick start and common commands
    ├── networking.md               # Network architecture, ports, DNS
    ├── data-modeling.md            # _raw vs data contracts, topic structure
    ├── historian.md                # TimescaleDB setup, backup, sizing
    ├── integration-patterns.md     # ERP integration patterns
    └── troubleshooting.md          # Common issues and fixes
```

## DataFlow Templates

Ready-to-use Benthos dataflows in `examples/databridges/flows/`:

| Template | Purpose |
|----------|---------|
| `historian.yaml` | `_raw` topics -> TimescaleDB |
| `mqtt_bridge.yaml` | External MQTT broker -> UNS |
| `opcua_bridge.yaml` | OPC-UA server -> UNS |
| `tasmota_bridge.yaml` | Tasmota IoT devices -> UNS |
| `erp_process.yaml` | ERP entity deduplication |
| `erp_to_timescale.yaml` | ERP persistence (UPSERT + history) |

See `examples/databridges/README.md` for the full list and usage instructions.

## Production Checklist

- Replace all `changeme` passwords (`grep -r "changeme" . --include="*.yaml" --include="*.example" --include="*.sh"`)
- Set `AUTH_TOKEN` from [Management Console](https://management.umh.app)
- Configure TLS (place certs in `./certs`, uncomment HTTPS block in `nginx.conf`)
- Restrict NGINX CORS headers (currently allows `*`)
- Set up database backups
- Tune `TS_TUNE_MEMORY` and `TS_TUNE_NUM_CPUS` for your hardware

## Resources

- [UMH Documentation](https://docs.umh.app/) -- official guides and config reference
- [Management Console](https://management.umh.app/) -- cloud management for UMH instances
- [UMH Core Repository](https://github.com/united-manufacturing-hub/united-manufacturing-hub) -- open-source platform
- [Benthos/Redpanda Connect](https://docs.redpanda.com/redpanda-connect/) -- dataflow processor docs

## Contributing

Contributions welcome. Before submitting:

- Test with a fresh `.env` from `.env.example`
- Verify: `docker compose up -d && docker compose ps`
- Validate: `docker compose config`
