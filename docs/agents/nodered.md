# Node-RED integration lanes

Node-RED is where the people who run the plant can see and change their own integrations. Every choice serves four questions, in this order:

1. Can the owner maintain it?
2. Can anyone understand it at a glance?
3. Is it clean?
4. Is there overview?

If a choice makes one of these worse, it is the wrong choice.

## In this stack

Node-RED runs at port 1880 with settings in `configs/nodered/settings.js`. It reaches HiveMQ at `hivemq:1883` and TimescaleDB at `timescaledb:5432`. Use the community edition and only the nodes you need.

## Building a lane

1. Write down per lane: the source, what is read, what is sent, when it counts as done, what happens on failure.
2. One tab per lane, named `<source> → <target>`. The tab description says in plain English what the lane does, the rules it follows and the settings it reads. Self-contained: no references to documents the owner cannot open.
3. Core nodes first: inject, http request, split, change, switch, filter, mqtt out, catch. A function node only when core nodes cannot do it, and then short.
4. Groups are the stages, left to right, for example: ask, check, keep, send. Errors go in their own group below. Plain-English names on every node and group: "ask the ERP", "only when changed", "send to UNS".
5. One debug node per stage, to the right of and below the node it watches. Off by default, except the one that shows what was sent.
6. No wire runs right to left. A loop goes through a named link pair.
7. Every group id is unique across all tabs; duplicates scramble the editor layout.
8. State that must survive a restart lives in the file context store or the database. Save progress only after the broker confirms.
9. Build against the real source system, not only against fixtures.

## Secrets

Credentials come from the environment or Node-RED's credential store, never from a flow's JSON. Strip surrounding quotes when a secret comes from an env file, and check its length before blaming the credential.

## Deploying to a running editor

1. Export the current flows and revision through the Admin API and compare with the repository version. Preserve unrelated tabs, config nodes, credential references and edits made by others.
2. Use revision-aware updates. On a conflict, fetch the new state and reconcile.
3. Verify the actual lane output and a fresh row in the historian. A successful upload only proves the definition arrived.
4. A JSON or API check does not prove the visual layout; say which check you did.

## Never

- References in the editor to specs or files the owner cannot see.
- Jargon in names or descriptions where plain English works.
- Rewriting a whole flow file to change one lane.
