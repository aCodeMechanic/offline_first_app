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
