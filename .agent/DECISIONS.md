# Architecture decisions
| Decision | Status | Rationale | Trade-off |
|---|---|---|---|
| Flutter mobile, Android emulator for verification | Accepted | Available locally (Pixel_9) | iOS untested |
| SQLite (sqflite) as source of truth | Accepted | Atomic INSERT of visit + pending status; query of due unsynced rows | Plugin; no web |
| ChangeNotifier + ListenableBuilder-style listeners | Accepted | Two screens, small state | Less structure than Bloc |
| Injectable FakeSyncApi with online switch and dropAck hook | Accepted | Reproducible failure/recovery and lost-ack test | Not real networking; in-memory server resets on restart |
| Single-flight sync worker with rerun flag | Accepted | No overlapping requests; covered by a test | No sync while terminated |
| "Syncing" not persisted | Accepted | Crash mid-request leaves the row pending → resent | Brief UI-only state |
| Random.secure 128-bit id instead of `uuid` | Accepted (replaces UUID pkg) | One less dependency; same idempotency property | Not RFC-4122 formatted |
| No connectivity_plus | Accepted | Connectivity ≠ endpoint reachability (guardrail) | Retries rely on backoff timer/triggers |
| Photo copied to app documents dir, local only | Accepted | Picker temp files can be purged | Orphan files not cleaned; not uploaded |
| Dropped real-SQLite ffi test | Accepted | Time for optional scope; persistence verified by emulator kill/relaunch | No automated SQLite test |
