# Verification record

## Final automated run
- [x] dart format --output=none --set-exit-if-changed lib test integration_test reported 20 files, zero changes.
- [x] flutter analyze --no-pub reported no issues.
- [x] flutter test --no-pub -r expanded passed 21 tests.
- [x] flutter test --no-pub integration_test/sqlite_test.dart -d DEVICE -r expanded passed both tests separately on Android 16 API 36 (emulator-5554) and iPhone 16 iOS 18.6 simulator.
- [x] git diff --check and common secret/generated artifact scan. No matches in reviewed project files.

## Coverage
- [x] Sync failure, stable-ID retry, lost acknowledgment, concurrent triggers, old records, timeout, capped backoff, restart, late-write prevention, timer deadline, storage recovery, unexpected error classification and mixed results across 52 visits.
- [x] Dark theme, empty list, save before response, required fields, repeated taps, simulated write failure, retained input, discard confirmation, startup recovery, local date boundaries, midnight refresh, resume, narrow layout at 200 percent text and retry controls.
- [x] Photo copy failure and rollback after duplicate insert preserve original and previously saved images.
- [x] Integration tests exercise three SQLite reopen cycles, date ordering, queue cursor, stored retry metadata, recovered photo input, offline save, actual Retry all action, online acknowledgment and unchanged row ID. Recovered image input is injected in this test.

## Android manual
- [x] Empty list, validation, camera and gallery paths, manual retry, automatic retry, failed status after force-stop, thumbnail enlargement and online recovery.
- [x] Killed app while external camera was active. New process recovered photo and requested details. Saved and synced. Another restart showed both photos and two synced rows, newest first.
- [x] Replaced screenshots and demo. AVFoundation reported 26.8 seconds and decoded sample frames.
- [ ] No physical disk exhaustion or physical device testing. Storage failure, large text and midnight transitions covered programmatically. Native iOS camera and gallery permission flows were not exercised. The stub never contacts a network service.
