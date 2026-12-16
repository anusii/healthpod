# Dart Local Analyse snapshots

Local Analyse reads blood pressure observations from the signed-in user's
Solid Pod, computes the existing Dart statistics and saves a summary. It does
not call the Central Analyser, read device-only records or share model keys.
The Central Analyse workflow is unchanged.

## Components

- [local_statistics.dart](local_statistics.dart): unchanged numerical core.
- [local_model.dart](local_model.dart): versioned JSON summary and validation.
- [local_model_pod.dart](local_model_pod.dart): authenticated SolidPod SDK boundary.
- [local_model_store.dart](local_model_store.dart): snapshot naming and CRUD.
- [local_analysis_session.dart](local_analysis_session.dart): cancellation,
  account-scoped cache, session generation and single-operation lock.
- [local_analysis_access.dart](local_analysis_access.dart): injectable session,
  clock and store dependencies.
- [local_analysis_runner.dart](local_analysis_runner.dart): fresh read,
  calculation, guarded save and cache update.

## Document version 1

The independent document kind is `healthpod-local-bp-summary`, schema version
`1`, algorithm version `local-bp-statistics-v1`. It stores UTC `created_at`,
`data_source: solid-pod`, scope `all-readable-pod-blood-pressure-records`,
input/valid/skipped/unreadable record counts, and systolic/diastolic/heart-rate
objects containing `count`, `sum`, unrounded `average` and `unit` (`mmHg` or
`bpm`). An empty measurement has sum zero and a null average.
The existing reader selects `.enc.ttl` files in the Pod blood-pressure folder;
input counts describe those selected files. Device records and other file
types are excluded. Validation of model creation time does not add observation
timestamp parsing or time-window filtering to the unchanged numerical core.

Input count equals valid BP count plus total skipped count. Unreadable count
is a subset of skipped count. Invalid/missing heart rate does not discard a
valid BP observation. Validation rejects unsupported versions, inconsistent
counts, invalid units, non-finite values and inconsistent sum/mean pairs.
Display uses the original `LocalMeasure.displayAverage`; saved values are not
rounded for display. No raw records, notes, per-observation timestamps, WebIDs,
keys or credentials are serialized.

UTC calendar fields must be valid, rather than relying on Dart's permissive
date normalisation. The timestamp inside a document must match its filename.
Snapshot filenames use nonnegative, JavaScript-safe UTC microsecond integers;
out-of-range device clocks fail saving before any resources are created.
The sum is a binary64 representation of the exact accumulation, so validation
allows absolute tolerance `1e-10 * measurement upper bound` between `sum / count`
and the unrounded mean.

The version 1 field contract is:

| Field | Type / rule |
| --- | --- |
| `kind` | `healthpod-local-bp-summary` |
| `schema_version` | `1` |
| `algorithm_version` | `local-bp-statistics-v1` |
| `created_at` | Valid ISO UTC calendar timestamp ending in `Z` |
| `data_source` | `solid-pod` |
| `scope` | `all-readable-pod-blood-pressure-records` |
| `input_record_count` | Valid observations + total skipped records |
| `valid_observation_count` | Systolic count = diastolic count |
| `skipped_record_count` | Read/JSON failures + invalid BP records |
| `unreadable_record_count` | Subset of total skipped records |
| `systolic` | `{count, sum, average, unit: mmHg}`, mean range 40-300 |
| `diastolic` | `{count, sum, average, unit: mmHg}`, mean range 20-200 |
| `heart_rate` | `{count, sum, average, unit: bpm}`, mean range 20-250 |

Counts are nonnegative integers at most `2^53 - 1`; heart-rate count cannot
exceed valid BP count. Sums/means are finite numbers, with null mean and zero
sum when count is zero. Display rounding is not part of the stored contract.

## Storage and privacy

Snapshots live under `healthpod/data/local_models/blood_pressure/`, separately
from observations and remote results. Filenames use UTC microseconds and 128
cryptographically random bits, with `.json.enc.ttl` suffix. Writes explicitly
use encryption, owner ACL creation and `overwrite: false`; no observation
directory key is inherited. New containers receive owner-only ACLs. Existing
container ACLs are not rewritten. URLs are resolved for the operation's owner
and passed as absolute URLs, rather than being retargeted on account change.

The configured SDK manages encryption, keys, ACLs and authenticated requests.
Source inspection and mock tests confirm the requested encryption/ACL/key
settings, not the ACL or ciphertext actually stored on a live server. Existing
container ACLs are not audited or changed. App guards cannot make SDK-internal
requests atomic with logout or account switching; already-started requests
remain subject to the SDK and server's authentication/permission enforcement.
SDK errors may include resource URLs, so diagnostic logs still need sanitising.
These summaries remain health information: encryption is not differential privacy,
and access already granted by the user or a compromised client is outside
this feature's guarantee. No aggregator is granted access automatically.

Every successful non-empty run creates a historical snapshot. Empty/invalid
datasets display their counts but create no snapshot or cache replacement.
A storage error preserves the computed result and explicitly says saving
could not be confirmed. A partially successful SDK write may leave a snapshot
behind even when the save reports failure; check Past Analyses before retrying.

## Cache and freshness

Only the latest successful non-empty calculation for one account is cached
in memory, with its original creation time and optional saved filename. Latest
means completed-run order, so a device clock adjustment cannot retain an older
calculation. The cache is a service-level API; history always reads Pod files,
and the current UI does not automatically redisplay the cached result.
Logout clears it; home account changes and session checks invalidate it.
Session expiry is detected on the next authenticated operation. Deleting the
cached snapshot invalidates that entry. Opening history does not replace the
latest calculation. Restarting the app loses the cache, not Pod history.
Each Analyse press reads current Pod records and recalculates; the cache is
never used as an observation source. Reading multiple files is not an atomic
Pod transaction, so concurrent edits can affect a run's input.
Delayed identity checks also revalidate the session generation before updating
shared state, so a stale history window cannot invalidate a newer account.
Home initialisation updates this cache only while mounted and while its
captured generation is current; late callbacks after logout are ignored.

## Cancellation and lifecycle

Cancel sets a cooperative token. Guards check cancellation and account/session
identity between asynchronous stages and before storage operations. Pending
file reads drain; workers do not start additional reads after cancellation.
The dialog shows Cancelling and remains owned until requests settle. A shared
in-memory operation lock also prevents a replacement chart from starting an
overlapping run. Disposed dialogs suppress late results and cache updates.

The SolidPod SDK exposes no HTTP abort operation. Already-started reads and
writes may finish, and an already-started save cannot be rolled back by Cancel.
Synchronous statistics run on the UI isolate and cannot be interrupted halfway
through; cancellation is checked before and after computation. A stalled SDK
request can delay completion of cancellation. No timeout is presented as an
abort. No persistence operation is started after a cancellation guard fails.

## History

Past Analyses lists snapshot filename timestamps newest first, opens and
validates the encrypted saved document without recomputation, and deletes only
the selected validated filename after confirmation. Empty history, listing
errors, read errors, corrupt/unsupported documents and delete failures have
separate messages. Close returns to the original Local Analyse dialog.
Equal timestamps use a deterministic filename tie-breaker, not an inferred
causal ordering. Ordering depends on device clocks; no server clock is stored.
An expired/changed history session clears its displayed snapshot/list.

## Manual verification

Run `flutter run -d windows --no-pub` and separately
`flutter run -d chrome --no-pub` from the repository. Use only an authorised
test Pod. These operations deliberately create/delete summary files in that
Pod; automated tests use in-memory fake Pod services instead.

1. Open Local Analyse: confirm Cancel, Past Analyses and Analyse actions.
2. Cancel before starting: no observations or model files should be read/saved.
3. Analyse: verify existing averages and valid/skipped counts, then the saved
   confirmation. Check history and open the original result.
4. Repeat quickly: snapshots must remain distinct, even at the same timestamp.
5. Close/restart, log into the same Pod and reopen history on another platform.
6. Add an authorised synthetic observation: a new analysis changes; an old
   snapshot remains unchanged. Device-only records remain excluded.
7. Cancel while reading: progress remains animated until pending reads finish;
   no result or new save should follow cancellation before the save started.
8. Cancel during saving: a completed snapshot may remain; inspect history.
9. Delete a chosen snapshot: cancel confirmation first, then confirm; only that
   snapshot should disappear. Observations and remote results must remain.
10. Verify logged-out history/analysis, account switching, light/dark themes,
    narrow windows and security key prompt dismissal.
11. With an empty test Pod, show no valid observations and create no snapshot.
12. Verify private model ACLs and encrypted contents using the Pod's authorised
    file/permission UI. Do not paste keys, plaintext health data or tokens into
    logs. Test connection/save failures only in a safe test environment.

### Verification reported on 17 December 2026

The developer completed real-Pod checks on Windows and Chrome: **32 passed,
0 observed failures, 4 additional items unverified**. Passed areas include
confirmation actions, correct statistics, successful saving, independent
snapshots, viewing, restart persistence, new synthetic observation sync with
fresh results, preservation of older results, cancellation/recovery, deletion
and confirmation, existing charts/observations, cross-platform history,
login-required behaviour, key prompts, themes and small windows.

The following are explicitly **not manually verified**:

1. Direct inspection of Local Model files in the Pod file interface.
2. Actual encrypted contents and owner-only access permissions on the server.
3. Account isolation with two real test accounts.
4. Empty analysis against an empty real test Pod.

These are recorded limitations, not prerequisites requiring extra accounts
before this experimental checkpoint can be reviewed or committed. Mock tests
cover account isolation and empty input; they do not replace these live checks.
Linux and Android testing is also pending. The existing Central Analyse issue
remains unresolved; its remote end-to-end service is not reported as passed.

The review reproduced and fixed stale identity callbacks, cache clock rollback,
invalid calendar normalisation and snapshot timestamp/name mismatch. It also
added deterministic ordering for tied timestamps and clarified partial-save
failure feedback. Statistical calculation, schema/algorithm versions and the
normal successful UI remain unchanged. A short analysis/history/cancel smoke
test on each platform is recommended after review; the revised save-failure
message is covered by synthetic tests, without forcing failures on a real Pod.

Before review, source/test hashes matched the implementation with 256 passing
automated tests. Additional regression cases verify the review fixes; final
validation on the reviewed source produced **264 passed, 0 failed, 0 skipped**,
including the optional Python reference comparison (200 synthetic cases) and
the ten-record repository sample (119.4 / 75.9 / 72.4).

Strict Flutter analysis, the repository-wide non-modifying format check,
licence checks (243 source files), changed-source LOC checks, and Git whitespace
checks passed. Windows Debug and Web builds passed; Web retained the existing
CupertinoIcons font-family warning and its Wasm dry run succeeded.

An additional `flutter test --no-pub --platform chrome
test/features/bp/analyser/local_model_test.dart` attempt did not complete:
headless Chrome launched, but the runner remained at `00:00 +0: loading` with
no test case result. The test command was stopped; the cause is undetermined.
This is not counted as a pass or as one of the native suite's skipped tests.
The standalone `import_order` tool is not installed locally and was not run.
No SDK/channel upgrade or CI bypass was used. These limits do not supersede
the developer's successful manual Windows/Chrome results recorded above.

## Future research

Versioned count/sum/unrounded-mean summaries provide a persistence foundation,
not federated learning or continual learning. A future aggregator needs a
separate consent/access design, per-user snapshot selection and deduplication,
compatible algorithm/scope versions, protection for small cohorts and a clear
privacy model. Never average user means without considering their counts, or
count repeated snapshots of the same user's observations as independent data.

For a future consumer, identify a snapshot by its authenticated owner Pod and
full model resource path (the filename is the snapshot ID). No WebID is stored
inside the JSON. Check kind, schema, algorithm, scope, units and count/sum/mean
invariants. Each document summarises the whole readable Pod scope at one run,
not an incremental update or an atomic transaction. Choose one approved
snapshot per user/scope for a round; do not sum a user's historical snapshots.
Device time alone cannot resolve clock skew, concurrent runs or stale uploads.
The document has no observation fingerprints or record IDs, so it cannot prove
that two summaries represent disjoint records. Future selection, consent and
deduplication policy require separate approval. No aggregator access, model
training, Federated Coordinator or federated-learning protocol is implemented.
