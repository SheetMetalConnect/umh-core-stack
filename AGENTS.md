# AGENTS.md

Instructions for AI coding agents (Claude Code, Codex, Cursor, Gemini CLI and others) working in this repository.

This repo is a Docker Compose starter stack for [UMH Core](https://docs.umh.app/): UMH Core, TimescaleDB, Grafana, HiveMQ CE, Node-RED, Portainer and NGINX. [README.md](README.md) is the human introduction; [CLAUDE.md](CLAUDE.md) holds the stack map.

## First-time setup (when a user asks you to set up this stack)

1. Clone the repo if it is not local: `git clone https://github.com/SheetMetalConnect/UMH-Core-Stack.git && cd UMH-Core-Stack`.
2. Check Docker is installed and running (`docker info`). If not, tell the user how to install Docker Desktop, OrbStack or Docker Engine for their OS and stop.
3. The stack needs an `AUTH_TOKEN` from a new instance at https://management.umh.app (free account). The user pastes it into their own terminal, never into the chat. In Claude Code, ask them to run `! tools/setup.sh`; elsewhere, ask them to run `tools/setup.sh` in a terminal. The script creates `.env` with random passwords, prompts for the token with hidden input, registers the two MCP servers and starts the stack.
4. Verify: `docker compose ps` shows all services healthy, `tools/umh status` returns JSON, Grafana answers on http://localhost:3000.
5. Deploy the historian flow so data reaches TimescaleDB: either through the Management Console (README, "Deploy the Historian"), or over the shell with [docs/agents/ssh-config-updates.md](docs/agents/ssh-config-updates.md) using `examples/databridges/flows/historian.yaml`. Ask before writing the config.
6. Optional demo data: `docker compose -f docker-compose.yaml -f examples/simulator/docker-compose.simulator.yaml up -d`, then check fresh rows with `tools/umh db query "SELECT count(*) FROM tag WHERE time > now() - interval '2 minutes'"`.

Report what is running, the URLs, and any step that did not pass. Never print `.env` contents.

## Where things are

| Path | What it holds |
|------|---------------|
| `docker-compose.yaml` | The stack |
| `configs/timescaledb-init/` | Historian schema, users and ERP example tables |
| `configs/grafana/provisioning/` | Datasources and dashboards |
| `configs/nodered/` | Node-RED settings |
| `examples/databridges/flows/` | Working bridge and dataflow examples |
| `examples/simulator/`, `examples/mcp/`, `examples/historian/` | Optional overlays |
| `docs/` | Data modeling, historian, integration patterns, networking, operations, troubleshooting |
| `docs/agents/` | Guides written for agents: safe deploys, the wiring model, evidence, Bloblang, dashboards, Node-RED, MCP |
| `.claude/agents/` | The specialist agents (Claude Code format; any agent can read them as instructions) |
| `tools/umh` | JSON-only CLI for inspecting the stack |
| `.mcp.json` | Recommended MCP servers: UMH docs and Redpanda docs |

## Managing UMH Core over SSH

UMH Core runs from one file, `/data/config.yaml`, and applies valid edits within seconds. The whole stack can be changed from a terminal without the Management Console. Use [docs/agents/ssh-config-updates.md](docs/agents/ssh-config-updates.md) for the procedure and [docs/agents/upgrading.md](docs/agents/upgrading.md) before changing `UMH_VERSION`.

## Specialist agents

| Agent | Use it for |
|-------|------------|
| `umh-operator` | Inspect the running stack and find the first hop where a message stops. Read-only. |
| `umh-flow` | Write and test dataflows, protocol converters and Bloblang mappings. |
| `umh-historian` | TimescaleDB queries, freshness, grants and schema migrations. |
| `umh-grafana` | Dashboards and panel queries built on real data. |
| `umh-nodered` | Integration lanes in Node-RED, one tab per lane. |

The operator diagnoses and hands the fix to the agent that owns it: a mapping to `umh-flow`, a Node-RED lane to `umh-nodered`, persistence to `umh-historian`, a dashboard-only defect to `umh-grafana`.

## Rules every agent follows

1. **Docs before config.** Look up UMH mechanics in the UMH docs MCP and Bloblang or Benthos components in the Redpanda docs MCP. benthos-umh plugins (opcua, modbus, s7comm and others) differ from upstream Benthos; UMH docs win for those. An undocumented behavior is inconclusive, not permission. See [docs/agents/mcp.md](docs/agents/mcp.md).
2. **Never use `umh flow add` on a stack that already has flows.** On some Core versions it appends a second top-level `dataFlow:` key and every earlier flow silently stops. Deploy as a whole-config replace with a backup and the gate in [docs/agents/config-integrity.md](docs/agents/config-integrity.md).
3. **`umh flow ls` is not health.** It shows desired state from the YAML. Health is running Benthos children, a clean `/data/logs/umh-core/current` and fresh rows in every sink.
4. **`docker cp` keeps the host file's uid.** UMH Core runs as `umhuser` (uid 1000); a wrong owner on `/data/config.yaml` causes a crash loop. Check and fix ownership after every copy.
5. **Never run the `umh-core` binary inside the running container,** not even `--help`. It is the service entrypoint.
6. **Secrets stay in `.env`.** Never commit it. Never put a password or token in a command argument, a committed file or output. Use `${VAR}` in configs.
7. **Ask before changing a live stack.** Name the target and the action. Reading is fine; restarts, config writes and offset changes need the user's go.
8. **Scan only networks you own,** and only when asked. Industrial devices can react badly to probes.
9. **Evidence over confidence.** A number in a log or ticket is not evidence until you find what produced it. Missing data is unknown, not zero. See [docs/agents/verify-before-diagnose.md](docs/agents/verify-before-diagnose.md).
10. **Repository tests are not live acceptance.** Report which one you ran.

## The `umh` CLI

```bash
tools/umh status                          # containers and health
tools/umh flow ls | flow get <name>       # desired state only
tools/umh topic ls | topic get <topic>
tools/umh db tables | db schema <table> | db query "<sql>"
tools/umh config show | config get <path>
tools/umh logs [service]
tools/umh grafana health | datasources | dashboards | dashboard-get <uid>
tools/umh scan <ip-or-range> [--probe]
```

All output is JSON. Requires `docker`, `jq` and `python3` with PyYAML; `nmap` is optional for scans. Container names match `docker-compose.yaml`; override with `UMH_CONTAINER`, `TSDB_CONTAINER`, `GRAFANA_URL`.

## Topics and contracts

`umh.v1.<location_path>.<data_contract>[.<virtual_path>].<name>`

- The enterprise segment is required in the location path.
- `_raw` accepts any structure without validation. Versioned model contracts look like `_modelname_vN`.
- Time-series payloads use exactly `timestamp_ms` (milliseconds since epoch) and `value`.
- Use the `uns:` input and output in flows, not `kafka:`.

Details: [docs/agents/uns-wiring-model.md](docs/agents/uns-wiring-model.md) and [docs/agents/bloblang.md](docs/agents/bloblang.md).
