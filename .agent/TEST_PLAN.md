# Verification plan
All checks start unverified. Mark pass/fail/not run only after execution.
## Automated (priority)
- [x] PASS (flutter test) Sync failure retains record, increments retry count and schedules retry; subsequent success marks same ID synced.
- [x] PASS (flutter test) Concurrent sync triggers do not duplicate in-flight work, or a local repository persistence test if time is limited.
Use injected fake API, repository and clock where useful; avoid real network and long sleeps.
## Manual on emulator/device
- [x] PASS Launch and verify empty state.
- [x] PASS (emulator + widget test) Reject blank shop name and missing outcome.
- [x] PASS Force stub offline; save visit and see pending/failed status.
- [x] PASS Terminate and relaunch app without clearing data; confirm same visit and status remain.
- [x] PASS Restore stub availability; verify retry succeeds and no duplicate list entry appears.
- [x] PASS Confirm synced status survives restart.
- [ ] PARTIAL (older unsynced visits sync: unit test; local-day filtering not tested) Confirm multiple visits and local-day filtering; older pending records still sync.
- [ ] NOT RUN (save button disabled while saving; DB error path not exercised) Check save error behavior and repeated save taps where feasible.
## Final commands
- [x] PASS dart format lib test
- [x] PASS flutter analyze
- [x] PASS (7/7) flutter test
- [x] PASS (Pixel_9 emulator) flutter run (actual emulator/device smoke test)
Record command outputs, failures and skipped checks in DEVELOPMENT_LOG.md. Do not label stub simulation as a real network test.
