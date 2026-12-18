# Verification plan
All checks start unverified. Mark pass/fail/not run only after execution.
## Automated (priority)
- [ ] Sync failure retains record, increments retry count and schedules retry; subsequent success marks same ID synced.
- [ ] Concurrent sync triggers do not duplicate in-flight work, or a local repository persistence test if time is limited.
Use injected fake API, repository and clock where useful; avoid real network and long sleeps.
## Manual on emulator/device
- [ ] Launch and verify empty state.
- [ ] Reject blank shop name and missing outcome.
- [ ] Force stub offline; save visit and see pending/failed status.
- [ ] Terminate and relaunch app without clearing data; confirm same visit and status remain.
- [ ] Restore stub availability; verify retry succeeds and no duplicate list entry appears.
- [ ] Confirm synced status survives restart.
- [ ] Confirm multiple visits and local-day filtering; older pending records still sync.
- [ ] Check save error behavior and repeated save taps where feasible.
## Final commands
- [ ] dart format lib test
- [ ] flutter analyze
- [ ] flutter test
- [ ] flutter run (actual emulator/device smoke test)
Record command outputs, failures and skipped checks in DEVELOPMENT_LOG.md. Do not label stub simulation as a real network test.
