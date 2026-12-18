# Architecture decisions
| Decision | Status | Rationale | Trade-off |
|---|---|---|---|
| Flutter mobile, Android emulator for verification | Accepted | Android and iPhone simulators verified | No physical device tests |
| SQLite (sqflite) as source of truth | Accepted | Atomic INSERT of visit + pending status; query of due unsynced rows | Plugin; no web |
| ChangeNotifier + ListenableBuilder-style listeners | Accepted | Two screens, small state | Less structure than Bloc |
| Injectable FakeSyncApi with online switch and dropAck hook | Accepted | Reproducible failure/recovery and lost-ack test | Not real networking; in-memory server resets on restart |
| Single-flight sync worker with rerun flag | Accepted | No overlapping requests; covered by a test | No sync while terminated |
| "Syncing" not persisted | Accepted | Crash mid-request leaves the row pending → resent | Brief UI-only state |
| Random.secure 128-bit id instead of `uuid` | Accepted (replaces UUID pkg) | One less dependency; same idempotency property | Not RFC-4122 formatted |
| No connectivity_plus | Accepted | Connectivity ≠ endpoint reachability (guardrail) | Retries rely on backoff timer/triggers |
| Photo copied to app documents dir, local only | Accepted | Picker temp files can be purged | Failed insert cleanup is best effort. No upload |
| Host SQLite FFI test | Superseded | Use SDK device integration test | Requires an emulator or simulator |
| Reuse flat Dart modules and SQLite v1 | Accepted | Preserve existing data, tests and small dependency graph | Split widgets by screen instead of introducing layers |
| Bound the stub delay before writing | Accepted | Future.timeout alone cannot cancel side effects | A real client must implement cancellation or its own deadline |
| Copy selected image at save | Accepted | Avoid permanent copies when navigating back | File and database commits are separate |
| Device SQLite test via Flutter SDK | Accepted | Exercises actual plugin and close/reopen without host native libraries | Needs emulator or device |
| Stable ID cursor and 25-row sync batches | Accepted | Successful writes remove queue rows without skipping remaining records | ID order rather than oldest first |
| Dedicated mobile ID dev.fieldvisits.app | Accepted for challenge | Avoid template branding and isolate development installations | Separate app sandbox, no prototype data migration |
| Apply committed sync changes to visible rows | Accepted | Avoid full queries per progress event | Reload on local insert, day change and resume |
| Separate SQLite, endpoint and unexpected failures | Accepted | Keep storage retries independent of persisted per-visit backoff | Unexpected errors need a new trigger |
| Recover Android picker result on startup | Accepted | Restore the photo after process death without draft persistence | Re-enter unsaved text |
