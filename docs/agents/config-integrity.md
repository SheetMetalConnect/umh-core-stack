# Config integrity: safe deploys on UMH Core

Read before any change to `/data/config.yaml` in the `umh-core` container.

All flows live in one `config.yaml` under one top-level `dataFlow:` list. On some UMH Core versions (observed on v0.44.x) `umh flow add` appended a second top-level `dataFlow:` key instead of merging into the list. YAML takes the last key, so `flow ls` and `config show` see only the final block and the reconciler stops every earlier flow. It looks like a successful deploy while every other flow disappears.

`flow ls` showing `state: active` for the flow you just added does not mean the deploy was safe.

## How to deploy

Never use `umh flow add` on a stack that already has flows. Deploy as a whole-config replace:

1. Back up, on the host and in the container, before every change:
   ```bash
   docker exec umh-core cat /data/config.yaml > /tmp/config.before.yaml
   docker exec umh-core cp /data/config.yaml /data/config.yaml.bak-$(date +%Y%m%d-%H%M%S)
   ```
2. Edit the `dataFlow` block in a local copy. Diff it: the number of `name:` entries may only change by the intended delta.
3. Validate the local copy: the YAML parses and there is exactly one top-level `dataFlow:` key.
4. Write it back through the Management Console, or copy it in and fix ownership (below). Core hot-reloads the file; a changed flow restarts within seconds. Wait about 20 seconds.
5. Run the gate, then the runtime proof.

For a risky change (DSN, pooler, broker URL), change one test flow first and watch its log for two minutes:

```bash
docker exec umh-core sh -c "grep -hE 'level=error' /data/logs/benthos-dataflow-<flow>/current | tail -20"
```

If a flow currently works, read the backup and confirm what "working" means before changing it. A logged error can coexist with successful writes. Never fix a working flow off a log line alone.

## The gate

After every change, all of these must pass:

- flow count equals the previous count plus or minus the intended delta (`grep -c "name:" /data/config.yaml` against the backup);
- exactly one top-level `dataFlow:` key: `docker exec umh-core grep -cE '^dataFlow:' /data/config.yaml` returns `1`;
- flows you did not touch are still listed;
- your flow is active and `/data/logs/umh-core/current` shows no error loop.

If any check fails, stop, restore the backup, verify and report. Deploy nothing more.

## Recovering an appended config

Merge the items of every extra `dataFlow:` block into the first list with matching indentation, de-duplicate by name (the appended one wins), remove the duplicate keys, validate a single key and a clean parse, write it back. Do this on a local copy and diff it.

## Ownership after `docker cp`

`docker cp` keeps the host file's numeric uid and gid. UMH Core runs as `umhuser` (uid 1000). With the wrong owner, Core's startup step that rewrites `config.yaml` fails with `permission denied` and the container crash-loops. Check and fix:

```bash
docker exec umh-core ls -la /data/config.yaml
docker exec -u root umh-core chown umhuser:umhuser /data/config.yaml
```

## `flow ls` is not health

`umh flow ls` reports the desired state parsed from the YAML. During a crash loop every flow still shows active while nothing runs, and `topic ls` and database reads come back empty. The application log is `/data/logs/umh-core/current` inside the container, not `docker logs`.

## Runtime proof

Require all three:

1. Actual Benthos children: `docker exec umh-core sh -c 'ls /data/logs | grep -c benthos-dataflow'`. Zero while `flow ls` says active means nothing runs.
2. Freshness in every sink: `SELECT max(time) FROM <table>`. A flat value is only a fault when the upstream source has data.
3. No current error loops in `/data/logs/umh-core/current` or the flow's own log.

## Stuck after a corrupted config

After a shadowed config, Core's state machine can wedge: `/data/logs/umh-core/current` loops with `invalid desired state ... for instance redpanda`. Restoring a good config does not clear it and no dataflow starts. One targeted `docker restart umh-core` clears it, after the user's go. Redpanda data and consumer offsets live on a separate volume and survive. Warnings like `not enough time left to reconcile` are normal in the first minutes.

## Recovering one flow without a deploy

A flow that is in the config but has no running child is a runtime problem, not a deployment. Do not use `flow add`, a config push or a container restart. Confirm the config and the gate, then restart only that flow's s6 services in this order:

1. `benthos-dataflow-<flow>/log`
2. `benthos-monitor-benthos-dataflow-<flow>/log`
3. `benthos-dataflow-<flow>`
4. `benthos-monitor-benthos-dataflow-<flow>`

Afterwards require exactly one Benthos child, one consumer member, connected input and outputs, no output errors and fresh rows in the sink. `s6-svstat` alone is not enough.

## Consumer lag on a shared topic

A UNS input can read the shared `umh.messages` topic while matching only one contract. Some plugin versions do not commit past non-matching records, so lag grows while nothing relevant is pending. Never seek on an assumption: stop the flow and its monitor, capture the committed offset and a fixed end offset, scan that closed range by metadata only, and seek to the captured number only when it holds zero matching events. Then prove processing with one idempotent test event.

## Credentials

Keep credentials in the environment or on stdin, never in command arguments or logs. Split a connection URI at its last `@`; passwords can contain reserved characters. After an authentication failure retry once at most, then stop and report the error without the secret.
