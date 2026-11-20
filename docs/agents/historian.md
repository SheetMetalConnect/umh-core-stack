# Historian database: reads, grants, gotchas

For reading the TimescaleDB historian, checking freshness and grants, and changing the schema. Schema source: `configs/timescaledb-init/`. Human guide: [docs/historian.md](../historian.md).

## Confirm the database first

This stack uses database `umh`. Older UMH Classic installs often use `umh_v2`. Confirm before querying:

```bash
docker exec timescaledb printenv POSTGRES_DB
```

A CLI pointed at the wrong database can return empty output that looks like "no data". Direct psql is the reliable read path:

```bash
docker exec timescaledb psql -U grafanareader -d umh -c "\dt"
docker exec timescaledb psql -U grafanareader -d umh -tAc "SELECT count(*), max(time), now() FROM tag;"
```

## Roles

| User | Role | Purpose |
|---|---|---|
| `postgres` | Superuser | Admin |
| `kafkatopostgresqlv2` | Writer | Dataflow persistence |
| `grafanareader` | Read-only | Dashboards and diagnosis |

A view or function the reader cannot reach looks identical to one that does not exist. Check before touching a query:

```sql
SELECT has_table_privilege('grafanareader', '<table or view>', 'SELECT');
SELECT has_function_privilege('grafanareader', '<function>()', 'EXECUTE');
```

A missing grant is a `GRANT`, not a reason to rewrite the query.

## Tables

- `asset`: equipment on the ISA-95 hierarchy (enterprise, site, area, line, workcell, origin_id; unique on that set).
- `tag`: numeric time series, hypertable, compressed after 7 days.
- `tag_string`: the same with a text value.
- `get_asset_id()`: resolves the hierarchy to an `asset_id`, creating missing assets.

```sql
-- latest readings
SELECT a.asset_name, t.tag_name, t.value, t.time
FROM tag t JOIN asset a ON t.asset_id = a.id
ORDER BY t.time DESC LIMIT 10;

-- is data flowing
SELECT count(*) FROM tag WHERE time > now() - interval '2 minutes';
```

Filter on `time` first (chunk pruning), use `time_bucket('5 minutes', time)` for aggregates, join `asset` for readable names.

## Freshness

Run `SELECT max(time), count(*)` per significant table and compare with its expected cadence. Silent for hours while its flow reports healthy is a silent flow failure. Silent for months is a dead or misconfigured flow. A flat value is only a fault when the source actually produced data.

## Before calling a metric missing

Search the init scripts and migrations for the keyword, list columns of every continuous aggregate and view, and rerun min, max and percentiles over the full history. See [verify-before-diagnose.md](verify-before-diagnose.md).

## Gotchas

- DSN strings to the Docker TimescaleDB need `?sslmode=disable`; without it the Go driver fails TLS negotiation quietly and init statements never run.
- `max_in_flight`: at most 20 for database flows (matches the PgBouncer pool), 64 for plain historian inserts. Very high values have crashed Redpanda.
- `POSTGRES_PASSWORD` only applies on the first init with an empty data directory. Changing `.env` later does nothing; use `ALTER USER`.
- Custom functions and views survive restarts but not a volume rebuild, and dashboards that use them go quietly empty. Keep them in an init or migration script.
- Restore with `pg_restore --data-only --disable-triggers --no-owner --no-privileges`, then re-run the grants; `pg_restore` strips them.
- PostgreSQL 13 to 17 and Classic to Core: COPY formats and the `asset` table differ. Compare columns and use `ALTER TABLE ... ADD COLUMN IF NOT EXISTS`.

## Schema changes

Change `configs/timescaledb-init/` for fresh installs; those scripts only run on an empty data directory. For existing databases write a numbered migration and run it explicitly. Verify both a fresh init and an upgrade. Grant the writer and reader what the new table needs. For a new ERP entity follow `configs/timescaledb-init/02-erp-schema.sql` and the `erp_process.yaml` and `erp_to_timescale.yaml` pair in `examples/databridges/flows/`.
