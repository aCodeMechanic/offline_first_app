# Development log
Record only observed facts.

## 2026-12-18 18:41–18:44 UTC: analysis and plan
- Goal: inspect the environment and propose a plan.
- Observed: Flutter 3.47.1 / Dart 3.13.1 (fvm). Devices: macOS, Chrome; emulators Pixel_9, Pixel_9_Pro, iOS Simulator. Repo was the default counter template.
- Human feedback: plan approved, with the optional stretches (photo, recording) added to scope.

## 18:44–18:47 UTC: M1–M5 core, sync, photo, tests
- Files: lib/{visit,visit_repository,sync_api,sync_service,screens,main}.dart; test/{sync_service_test,form_test,memory_repo}.dart; ios/Runner/Info.plist (camera/photo strings); pubspec (sqflite, path, image_picker, path_provider). Removed template test/widget_test.dart.
- Commands: `dart format lib test` (7 files changed); `flutter analyze` → No issues found; `flutter test` → 7 passed.
- Committed fa2c197 on branch claude/project-thread-em57dh.

## 18:47–18:50 UTC: M6 emulator smoke test and recording (Pixel_9, Android 16)
- `flutter run -d emulator-5554` built and launched.
- Observed: empty state shown; blank save → "Shop name is required" and "Choose an outcome"; camera photo captured (emulator virtual scene) and thumbnail shown; save with stub offline → "Visit saved on this device" and "Failed – will retry", with the attempt count going 1 → 4 over ~14 s (backoff timer).
- `am force-stop` (process confirmed gone) then relaunch → same visit, photo and Failed status (attempt 4) still present.
- Stub switched online → Syncing → Synced, single list entry. Force-stop and relaunch → still Synced.
- Recorded with `adb shell screenrecord` → docs/demo.mp4 (16 MB; ffmpeg not available to compress).
- Issue found: validation errors stayed visible after the fields were fixed. Fix: `autovalidateMode: onUserInteraction`. Re-ran analyze (clean) and test (7 passed). Not re-verified on the emulator.

## Not run
- iOS simulator, multi-day filtering on a device (covered by a unit test only), DB-error-on-save path (code path exists, not exercised).

## Approved rebuild (Dec 19, local device time)
- Reconstructed runnable baseline from HEAD after finding incomplete main and deleted sources. Kept SQLite v1. flutter test --no-pub -r expanded passed 7 tests. New local calendar boundary test passed separately (memory repository).
- Baseline flutter run --no-pub -d emulator-5554 --no-resident launched. Added Material 3 themes, cards, summary, overflow controls, choice chips, calendar refresh and load recovery. Two form tests passed including blocked insert and failure. Fixed two brace diagnostics, flutter analyze --no-pub clean.
- Sync milestone: moved timeout before simulated write, cleared stale retry fields, bounded storage error retry. Eight targeted sync tests passed including worker restart and late-write prevention.
- Copied photos at save time, added preview/removal and missing-photo fallback. Flutter run on Android 16 emulator-5554 preserved an existing visit. Observed form validation, camera capture and offline save of Maple Market, failed status and newest-first ordering. Force-stop/relaunch retained both visits and photo. Overflow recovery produced two synced visits. Another restart retained both acknowledgments.
- Gallery was empty. Automatic review blocked exporting a private app photo to shared storage. Used the public bundled launcher icon as a gallery fixture instead, verified preview and removed the fixture. Recorded docs/demo.mp4 using adb screenrecord. Sandboxed Swift media check failed. Local AVFoundation decoded sample frames and reported 20.68 seconds.
- Fixed final brace lint. dart format lib test completed, flutter analyze --no-pub clean, flutter test --no-pub -r expanded passed all 12. Updated README and verification records. No publishing.
- git diff --check clean. Reviewed status and scanned tracked paths and source for common credential patterns and generated artifacts. No matches. Preserved pre-existing .agent/README.md index discrepancy.

## Hardening pass
- Removed unused Cupertino icons and added SDK integration_test in dev dependencies. flutter pub get --offline succeeded. Android ID changed to dev.fieldvisits.app. Source data in prototype install left intact.
- Separated expected sync, SQLite and programming errors. Added keyset batches and aggregate scheduling. 12 targeted sync tests passed including timer, mixed batches and storage retry. Android integration_test/sqlite_test.dart passed after three real SQLite reopen cycles.
- Replaced overflow demo control with a labelled switch, added summary and cards, retry timing, one lifecycle listener, confirmation before discarding edits and failed photo cleanup. Initial narrow-layout and lifecycle tests failed. After fixing wrapping and simulating valid lifecycle transitions all four lifecycle tests passed. SQLite reopen test passed on iPhone 16 simulator too.
- Branded both mobile targets. Android emulator confirmed required field errors, camera, offline save, restart with thumbnail, switch recovery and enlarged image.
- Added a device workflow test using recovered photo input, SQLite, manual retry and simulated online recovery. Both integration tests passed on emulator-5554 and iPhone 16 simulator (iOS 18.6). Flutter integration run cleared the earlier demo state, so the README calls for disposable test devices. Reinstalled normal app with flutter run --no-pub --no-resident -d emulator-5554.
- Final dart format --output=none --set-exit-if-changed lib test integration_test returned 20 files unchanged. flutter analyze --no-pub clean. flutter test --no-pub -r expanded passed 21. No real network used.
- Verified final gallery attachment with app icon fixture, Retry all, force-stop persistence and zoom dialog. Killed process while camera active, observed new PID and recovered picker result. Saved second visit, synced and relaunched. Two synced visits with thumbnails, newest first. Recorded docs/demo.mp4 (26.8 s, sampled with AVFoundation), updated screenshots, README and architecture diagram.
- Created local codex/field-visits from existing HEAD. Verified backup hash for pre-existing staged .agent/README.md template, then unstaged only that entry to match its working-tree deletion. No commit or push. Reviewed status, whitespace and common secret/file patterns.
