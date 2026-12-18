# Project memory
Status: core and all optional stretches implemented and verified on the Pixel_9 emulator (2026-12-18). Not pushed or published.
## Stable context
- Flutter 3.47.1 / Dart 3.13.1 via fvm. Smoke-tested on the Pixel_9 emulator (Android 16). Web is unsupported (sqflite).
- Stack: sqflite, path, image_picker, path_provider; ChangeNotifier; constructor injection; no uuid (Random.secure 128-bit hex id).
- Work branch: claude/project-thread-em57dh (local commits only; push needs human approval).
- Stub: FakeSyncApi starts offline; app-bar switch toggles it. In-memory, so it resets on restart.
## Current state
- Verified: format, analyze (clean), 7 tests passing, emulator kill/relaunch, offline→online retry, photo, recording at docs/demo.mp4.
- Not verified: iOS simulator; DB-error-on-save path.
- Next action: human review; decide on publishing the repo.
