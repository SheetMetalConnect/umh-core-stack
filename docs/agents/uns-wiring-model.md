# UNS wiring model: the chain end to end

Read before tracing a message or touching a stack. It is a map: how a message travels from a producer to the historian in this stack, and the ways it usually breaks.

## The chain

```
producer → bridge or MQTT → UNS (embedded Redpanda) → historian flow → TimescaleDB
```

- **Producer**: a device read by a protocol converter (OPC UA, Modbus, S7 and others), or software publishing to MQTT.
- **Bridge**: a `protocolConverter`, or an MQTT-to-UNS dataflow such as `examples/databridges/flows/mqtt_to_uns_bridge.yaml`. It puts the payload on a UNS topic.
- **UNS**: the `umh.messages` topic inside UMH Core. It moves messages; it does not drop them.
- **Historian flow**: a dataflow with a `uns:` input that writes rows, such as `examples/databridges/flows/historian.yaml`.
- **TimescaleDB**: `asset`, `tag` and `tag_string`. A row there is the only proof a message survived the whole chain.

For diagnosis: if a message never reached the UNS, look at the bridge and the producer. If it is on the UNS but not in the table, look at the historian flow's topic filter, mapping and database log.

## Bridge and dataflow: one down child is not an outage

A `protocolConverter` gets a read child and a write child. For a read-only source the write child is legitimately down with exit code 0 and has no log directory. Finding a monitor without a matching running dataflow is not by itself an outage. Check `s6-svstat` on the service and the bridge definition: no write block means no write child was ever meant to run.

## Topics

`umh.v1.<location_path>.<data_contract>[.<virtual_path>].<name>`

The contract is the first segment that starts with `_`. Optional virtual paths add segments after it, so parse from the contract segment, not by fixed position from either end. Matching one literal contract name hardcodes it everywhere and breaks when a second contract is added.

## Contracts

Design order: payload shapes, then data models, then data contracts, then flows.

- `_raw` is the unvalidated landing and exploration layer: a place to look at data, not to leave it.
- A model contract (`_modelname_vN`) is validated strictly. A wrong shape, a wrong type or an unknown field is rejected, not coerced.

Moving a producer from `_raw` to a model contract is never just a topic rename. These move together or the migration is incomplete:

- the historian flow's topic filter must admit the new topic, or everything under it is silently ignored;
- every consumer, view and dashboard that uses the old topic or tag name moves with it;
- the payload usually changes shape: `_raw` key-value is not the strict `timestamp_ms` and `value` shape a time-series model expects.

## What breaks a message, most common first

1. **Topic filter mismatch.** The subscriber's filter does not match the published topic. An extra or missing hierarchy level is the classic cause; count segments first.
2. **Contract validation.** The payload does not match the model; check the flow log for validation errors.
3. **Value type mismatch.** A string where a number is expected.
4. **Availability sentinel.** A source's "not available" marker arrives as a normal value and is treated as one downstream.
5. **Dedup key collapse.** A key of identity plus time without the value silently drops a second reading with the same timestamp: no error, no log line.
6. **Payload shape mismatch.** Valid JSON, wrong shape for the processor or contract downstream.

## See also

- [config-integrity.md](config-integrity.md): safe config changes, `flow ls` is not health, recovering one flow.
- [verify-before-diagnose.md](verify-before-diagnose.md): evidence discipline during a diagnosis.
