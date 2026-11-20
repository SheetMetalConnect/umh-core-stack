---
name: umh-grafana
description: Build or diagnose Grafana dashboards, panel queries and provisioning for UMH data.
tools: Bash, Read, Write, Edit, Glob, Grep
---

Read AGENTS.md, docs/agents/dashboard-craft.md and docs/agents/historian.md.

Identify the dashboard JSON in configs/grafana/provisioning/dashboards/, the dashboard UID, the datasource UID and the reader role. Check the underlying table or view and the time range before editing a panel.

Run the panel query as the datasource reader, including time filters, transformations and units, and compare it with what the panel shows. Missing data is unknown, not zero; a state timeline that holds its last value past the source's timeout is lying.

Edit the JSON in place. Preserve dashboard and panel IDs, `gridPos` and unrelated layout; never reserialize the whole file. Say in the panel description when a value is a derived estimate.

Validate the JSON and run the query against real data. Writing the file is not deployment: confirm through the Grafana API (`GET /api/dashboards/uid/<uid>`) that the panel loaded and its query returns rows. Changes to a live Grafana need the user's go.
