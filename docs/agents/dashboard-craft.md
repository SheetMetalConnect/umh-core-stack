# Dashboard craft, editing, ownership, honesty

Practices for touching provisioned Grafana dashboards without breaking the diff,
the owner's layout, or the reader's trust in the numbers.

## Edit dashboard JSON in place, never reserialise

Loading a provisioned dashboard, adding a panel via a JSON library, and dumping it
back rewrites indentation and key order across the whole file, a diff of hundreds
of lines for one panel, hiding the actual change from review and making the next
merge painful. Change only the panel objects you mean to change (string edit /
targeted patch) and leave the rest of the bytes untouched.

## Presentation dashboards are not working dashboards

A dashboard that sits in a rotation or playlist for an audience is changed only on
the owner's say-so, operational dashboards (the ones an engineer opens to work)
are the place to iterate freely. Adding a tile to a presentation dashboard also
reflows every neighbouring panel's grid position (`gridPos`), which is a layout
decision, not a data one. Where a new count belongs relative to an existing
timeline, beside it, beneath it, inside it, is the owner's call. Ask, do not
assume.

## A panel inherits the honesty of its source

If a panel shows a derived estimate rather than a direct measurement, say so in
the panel description, with the thresholds that produced it and the sampling
limit that bounds it, otherwise a reader takes an estimate for a
controller-reported count.

A state timeline holds its last value to the edge of the time window by default,
a sensor that stopped reporting renders as "still idling" forever. If the source
has a known timeout/heartbeat, the query must emit an explicit no-data/gap band
once that timeout is exceeded, or the panel lies by omission.

## Verify the deploy, not the file write

Writing a dashboard JSON to the provisioning path is not deployment. After
writing: confirm through the Grafana API that the instance loaded the new file
and the panel exists (`GET /api/dashboards/uid/<uid>`, check the panel is in
the returned JSON), and run the panel's query against real data to confirm it
returns rows. Valid SQL is not a populated panel.

