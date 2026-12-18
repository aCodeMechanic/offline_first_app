# Field Visit App

Offline-first Flutter app for logging shop visits. Visits are saved on the device first, show a durable sync status, and are synced to a **local stub endpoint** with automatic retry. There is no real network or backend.

Demo recording (Android emulator, about 1 min): [docs/demo.mp4](docs/demo.mp4)

## Prerequisites

- Flutter 3.47.1 / Dart 3.13.1 (stable). These are the versions it was tested with.
- An Android emulator or iOS simulator. It was tested on a Pixel 9 emulator running Android 16 (API 36). sqflite has no web support, so Chrome won't work.

## Run

```bash
flutter pub get && flutter run
```

## Tests

```bash
flutter analyze
flutter test
```

There are 7 tests, all passing: 6 sync/retry unit tests and 1 form-validation widget test.

## Architecture

```
lib/
  visit.dart             Visit model, SyncStatus, random 128-bit id
  visit_repository.dart  VisitRepository interface + SQLite (sqflite) implementation
  sync_api.dart          SyncApi interface + FakeSyncApi stub (idempotent upsert by id)
  sync_service.dart      ChangeNotifier: single sync worker, timeout, capped backoff
  screens.dart           TodayScreen (list) and LogVisitScreen (form + photo)
  main.dart              Wiring through constructor injection, start/resume triggers
```

- **SQLite is the source of truth.** A visit and its initial `pending` status go in with a single INSERT. The UI reports "saved" only after that INSERT commits.
- **Sync status** is one of `pending`, `failed` or `synced`, and it is persisted along with `attempts`, `next_attempt_at` and `last_error`. "Syncing" is shown in memory only and never written to the database. If the app dies mid-request, the row is still pending and is simply sent again.
- **Retry:** one worker runs at a time. Extra triggers queue a rerun and never start a second concurrent pass. Each request has a 10 s timeout. Backoff runs 2, 4, 8, 16, 30, 30… seconds; the delay is capped but the number of attempts is not. Every pass scans **all** unsynced visits, not just today's.
- **What triggers a sync:** app start, app resume, saving a visit, the scheduled backoff timer, the Retry button or banner (which skips the backoff wait), and switching the stub back online.
- **Idempotency:** the same visit id is sent on every retry, and the stub upserts by id. That makes a lost acknowledgement harmless, which is covered by a test.
- **Photo:** taken with `image_picker` (camera or gallery) and copied into the app's documents folder, so it survives restarts. The path is stored on the visit. Photos stay on the device and are not uploaded.

Dependencies: `sqflite`, `path`, `image_picker`, `path_provider`.

## Offline demo (simulated)

1. Launch the app. The stub starts **offline**; the switch in the app bar controls it.
2. Log a visit. It saves immediately and shows **Failed – will retry** with the last error and the attempt count. The attempt count keeps rising as the backoff timer retries.
3. Kill the app (swipe it away, or run `adb shell am force-stop com.example.offline_first_app`), then relaunch it. The same visit, photo and status are still there.
4. Turn the **Stub online** switch on. The visit goes Syncing → **Synced**, and the list has no duplicate.
5. Kill and relaunch again. It still shows Synced.

The stub's "server" lives in memory, so it resets whenever the app restarts. Remote dedup across app restarts is therefore **not** demonstrated. It depends on a real server enforcing upsert by id.

## Implementation status

| Requirement | Status |
|---|---|
| Two screens: today's visits and the log visit form | Done |
| Shop name required and trimmed, outcome required, note optional | Done (widget test plus a manual check) |
| Saved on the device, survives restart | Done (manual kill/relaunch on the emulator) |
| Visible, durable sync status; stub sync; retry of failures | Done (unit tests plus a manual check) |
| Optional: shop-front photo | Done (emulator camera, manual check) |
| Optional: automated sync/retry test | Done |
| Optional: recording | Done, see `docs/demo.mp4` |

**Known limitations**
- No background sync while the app is terminated. Pending visits are picked up on the next start or resume.
- Sync is simulated. `FakeSyncApi` is the only `SyncApi` implementation.
- Photos are stored locally only. Orphaned photo files from abandoned forms are not cleaned up.
- No edit or delete of visits, and no database migrations beyond v1.
- Not tested on the iOS simulator. The Info.plist camera and photo permission strings are added but untested.

## What I would change next

Replace the stub with a real HTTP `SyncApi` against an endpoint that upserts by visit id (for example `PUT /visits/{id}`), upload photos separately, and add OS-scheduled background sync (WorkManager on Android, BGTaskScheduler on iOS) that reuses the same `SyncService`, so pending visits sync even when the app isn't opened.

## Development evidence

See `.agent/DEVELOPMENT_LOG.md`, `.agent/DECISIONS.md` and `.agent/TEST_PLAN.md`.
