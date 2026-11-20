# MCP servers for UMH work

Two public documentation servers cover almost every question an agent has while working on this stack. Both are read-only and need no account.

| Server | URL | Use it for |
|--------|-----|------------|
| UMH docs | `https://docs.umh.app/~gitbook/mcp` | UMH Core config, topics, data contracts, bridges, benthos-umh plugins, deployment |
| Redpanda docs | `https://docs.redpanda.com/mcp` | Bloblang functions and methods, Benthos / Redpanda Connect processors, inputs, outputs, testing |

## Setup

**Claude Code** picks them up from `.mcp.json` in this repo. Approve them when asked, or add them for all projects:

```bash
claude mcp add --transport http umh-docs https://docs.umh.app/~gitbook/mcp
claude mcp add --transport http redpanda https://docs.redpanda.com/mcp
```

**Other clients** (Cursor, Codex, Claude Desktop and others) take the same two HTTP URLs in their MCP configuration.

## Database access

For read-only SQL access to the historian, see [examples/mcp/](../../examples/mcp/README.md). Use the `grafanareader` role, never the writer or superuser.

## Rules

- UMH docs win for anything UMH-specific; benthos-umh plugins differ from upstream Benthos.
- Do not use UMH Classic documentation for UMH Core.
- If neither server documents a behavior, treat it as unknown and say so.
