# Guardrails
- Local database is the source of truth. Never wait for remote success to save a visit.
- Persist visit and initial pending status atomically. Mark synced only after acknowledgment. If acknowledgment is lost, retry using the same ID; use idempotent upsert semantics in the stub. Do not claim cross-restart remote deduplication unless implemented and tested.
- One sync worker at a time; no overlapping attempts for the same record. Apply timeout and capped exponential backoff (e.g. 2, 4, 8, 16, 30 seconds). Cap delay, not total attempts. Manual retry may bypass delay. Persist retry metadata; scan all unsynced visits, not only today's.
- Recover pending work on startup/resume. Cancel timers and dispose listeners; avoid tight loops. Never treat connectivity status as proof of endpoint reachability.
- Prefer SQLite, constructor injection, ChangeNotifier and a small repository/service split. No unnecessary layers, code generation, backend, auth or background service.
- Use only necessary packages; verify compatibility locally. Do not modify unrelated files, use destructive Git commands, expose secrets, use employer code, or publish without approval.
- Do not fake test results, logs, recordings or completed work. Document blockers. Ask before scope expansion or risky changes.
