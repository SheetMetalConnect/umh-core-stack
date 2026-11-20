# Updating UMH Core over SSH

UMH Core does not need the Management Console to change its configuration. Everything an instance runs, flows and bridges included, lives in one file: `/data/config.yaml` inside the `umh-core` container. Core watches that file and applies valid changes within seconds, without a restart ([Config File](https://docs.umh.app/usage/instances/config-file)).

That makes the whole stack manageable from a terminal: SSH into the host, edit the file, verify. An agent with shell access can do the same, which is what the agents in `.claude/agents/` are built for.

The catch: invalid YAML or a broken edit can stop every flow at once, and recovery then needs shell access anyway. Follow the procedure below every time.

## Procedure

Run on the Docker host (over SSH):

```bash
# 1. Back up. Core also keeps the last 100 versions in /data/config-backups/ (v0.44.20+).
docker exec umh-core cat /data/config.yaml > config.before.yaml
cp config.before.yaml config.new.yaml

# 2. Edit config.new.yaml: add or change entries under the single top-level dataFlow: list.

# 3. Check: parses, exactly one dataFlow: key, flow count changed only by your delta.
python3 -c "import yaml,sys; yaml.safe_load(open('config.new.yaml'))" && echo parse-ok
grep -cE '^dataFlow:' config.new.yaml            # must be 1
grep -c 'name:' config.before.yaml config.new.yaml
diff config.before.yaml config.new.yaml

# 4. Write it back with the right owner (Core runs as umhuser, uid 1000).
docker cp config.new.yaml umh-core:/data/config.yaml
docker exec -u root umh-core chown umhuser:umhuser /data/config.yaml

# 5. Verify after about 20 seconds.
docker exec umh-core sh -c 'ls /data/logs | grep -c benthos-dataflow'
docker exec umh-core tail -50 /data/logs/umh-core/current
```

Then check fresh rows in the target table. Details on each check and on recovery: [config-integrity.md](config-integrity.md).

## Rolling back

```bash
docker cp config.before.yaml umh-core:/data/config.yaml
docker exec -u root umh-core chown umhuser:umhuser /data/config.yaml
```

Or use `/data/config-backups/`. The newest backup mirrors the bad write; take the one before it.

## Things to know

- `config.yaml` holds `AUTH_TOKEN`. Never copy it into a repository or paste it into a chat.
- Never run the `umh-core` binary inside the container to test anything; it is the service entrypoint.
- Changes the Management Console makes also land in this file. Avoid editing in both places at the same time.
- Upgrading the Core version is a separate step: change `UMH_VERSION` in `.env` and run `docker compose up -d umh`. Read [upgrading.md](upgrading.md) first.
