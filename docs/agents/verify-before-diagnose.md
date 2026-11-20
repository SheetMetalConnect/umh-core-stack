# Verify before diagnose: evidence discipline


Habits that separate a real root cause from a confident wrong answer, learned the
hard way across several stalled diagnoses.

## A metric "we can't show" often already exists

Before concluding a metric is impossible (sample rate too low, data too sparse,
etc.), check whether it is already computed:
- `grep` the migrations for the entity/keyword.
- List the columns of every rollup/continuous-aggregate/policy table.
- List the analytics views.

A derived metric that already exists is almost always cheaper to surface on a
dashboard than the investigation into why it supposedly can't exist.

## A number in a log, handover, or ticket is not evidence

Before building a diagnosis (or a fix) on a quoted rate/count, find what produced
it: the capture, the rows, or the config. If you cannot find it, label it
**unverified** in the report and state what would settle it, do not silently
carry it forward as fact.

Watch for the same unverified number resurfacing in unrelated places (it may mean
something else there) and for it having been written into an architecture/design
doc as a settled rule. Once a guess is codified as a rule, it becomes
self-confirming, never codify an assumption without the evidence sitting next to
it.

## Stats need the full window; synthetic rows hide inside real ones

A min/max/percentile computed over a short window (a day) can be orders of
magnitude off from the full history. Rerun over the entire series before trusting
an extreme value.

Then check outliers for synthetic fingerprints before trusting them: exact-second
or exact-interval timestamps, round values, low cardinality (a handful of distinct
values across a whole hour). Test data and real measurements are the same type in
the database, indistinguishable without checking provenance.

**Never delete suspected test rows on discovery.** Establish where they came from
first; a mis-identified real reading deleted as "test noise" is not recoverable.

## Message counts can't tell you what distinct timestamps can

A repeated reading and a fresh reading look identical on the wire, counting
messages cannot distinguish "the producer resends the same value" from "the source
genuinely updates that often". Counting **distinct source timestamps** at each hop
can.

When a chain is suspected of thinning data, also check every dedup/idempotency key
in the chain for whether it includes the value or only identity + time. A key of
`(entity, field, source_time)` silently drops a second reading that shares a
timestamp with the first, no rejection, no log line, and everything downstream of
that drop just goes missing.

## Verify the direction of a bottleneck before proposing a fix

Don't fix the layer that's easiest to point at. Read the suspected component's
actual source or config: does it debounce/throttle, or forward everything
unchanged? A device with no configurable report interval at all is the ceiling,
not the integration layer sitting in front of it. Reading source code can settle
in minutes what a day of measurement could not.

## Idempotency journal is not a historian

A dedup/idempotency journal that also stores full machine-rate telemetry
duplicates what the historian already holds, and couples the measurement insert
to the journal claim succeeding. Keeping that duplication can be a legitimate
choice, but make it a conscious design decision, not a default. Frame it as a
design question, not automatically a size problem: a storage budget may make the
size irrelevant.
