# Bloblang and UMH dataflow mappings

For building, reviewing or testing a UMH Core dataflow, protocol converter or Bloblang mapping.

## Sources of truth, kept separate

- **UMH docs MCP** (`https://docs.umh.app/~gitbook/mcp`) for anything UMH-specific: topics, contracts, payload formats, benthos-umh plugins. Do not fall back to UMH Classic documentation. Undocumented behavior is inconclusive.
- **Redpanda docs MCP** (`https://docs.redpanda.com/mcp`) for Bloblang syntax, processors, linting and tests.
- When docs do not settle runtime behavior, read the upstream source at the tag the stack runs: UMH Core `pkg/config/config.go` for config keys; benthos-umh `uns_plugin/` for UNS validation; Redpanda Connect for Bloblang. A newer checkout never overrides the deployed version.

## Work locally first

1. Read the complete processor and its pipeline before changing a mapping.
2. Lint and test: `rpk connect lint <file>` and `rpk connect test <file>` where tests exist. A local `rpk` shows current upstream syntax; it does not prove the UMH runtime ships the same Connect version.
3. Apply a deprecation or migration only with evidence for the UMH version you run.
4. Compare timestamps as instants, as epoch integers at an explicit precision. Never compare formatted strings.

Inside a YAML `|` block, `#` starts a Bloblang comment. Prefer `mapping:` in new configs; existing `bloblang:` blocks are fine.

## UMH contract checks

Verify against current UMH docs before changing:

- Topics follow `umh.v1.<location_path>.<data_contract>[.<virtual_path>].<name>`; the enterprise segment is required.
- `_raw` accepts any structure without validation.
- Model contracts follow `_modelname_vN`, for example `_production_v1`.
- `_erp`, `_mes` and `_analytics` are not built-in contracts.
- Time-series payloads use exactly `timestamp_ms` and `value`. Relational payloads are JSON objects.
- `_historian` belongs to the Classic migration path; UMH Core uses `_raw` and has no automatic database integration.

Docs: [topic convention](https://docs.umh.app/usage/data-infrastructure/topic-convention), [data contracts](https://docs.umh.app/usage/data-infrastructure/data-contracts), [payload formats](https://docs.umh.app/usage/data-infrastructure/payload-formats), [Bloblang](https://docs.redpanda.com/redpanda-connect/guides/bloblang/about/), [unit testing](https://docs.redpanda.com/redpanda-connect/configuration/unit_testing/).

## Time

- Decide first whether a value is an instant, a local wall-clock time, a date or a duration.
- Keep the input offset while parsing; store and compare instants in UTC.
- Never guess a timezone for a timezone-less source. Use an IANA zone such as `Europe/Amsterdam` when daylight saving matters; a fixed `+01:00` is not the same.
- `timestamp_ms` is milliseconds since the Unix epoch. A `timestamp_ms` field holding RFC 3339 text is a contract mismatch.
- Keep event time, ingestion time and processing time apart. Do not replace a valid source time with `now()`.
- Postgres `timestamptz` stores an instant and displays it in the session timezone.

```bloblang
# UMH time-series envelope from a source timestamp
root = {
  "timestamp_ms": this.source_time.ts_unix_milli(),
  "value": this.value,
}
```

```bloblang
# Wrong: equivalent instants can have different text
root.same = this.source_time == this.database_time

# Right: compare on the timeline
root.same = this.source_time.ts_unix_milli() == this.database_time.ts_unix_milli()
```

Use `timestamp_unix_milli()` only for a deliberate processing-time stamp, and never `timestamp_unix()` for `timestamp_ms`.

## Tests for every time conversion

- the same instant as `Z` and with a non-zero offset;
- fractional seconds at the intended precision;
- a value just before and after UTC midnight when a date is derived;
- a daylight-saving transition when local time is involved;
- a guard that tells seconds, milliseconds, microseconds and nanoseconds apart;
- missing or invalid timezone input and the chosen error behavior.
