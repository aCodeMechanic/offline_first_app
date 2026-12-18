# Field Visits

Log a shop visit with a name, outcome, optional note and photo. The app saves to SQLite before it attempts sync. Two Material 3 screens support light and dark themes.

[Watch the 27-second Android demo](docs/demo.mp4) · [Verification record](.agent/TEST_PLAN.md) · [Design decisions](.agent/DECISIONS.md)

<img src="docs/visits.png" width="270" alt="Today's visit with a failed demo sync, scheduled retry and visible offline switch"> <img src="docs/form.png" width="270" alt="Log visit form with an outcome, notes and a photo">

## Run

Install Flutter stable with Dart 3.13.1 or a compatible newer Dart 3 SDK. The verified setup used Flutter 3.47.1 and Dart 3.13.1. Configure the Android SDK and start an emulator. On macOS you can also use an iOS simulator with Xcode. Check `flutter doctor` and `flutter devices` if the device is missing.

From the repository root, substitute your device ID as needed.

```sh
flutter pub get && flutter run -d emulator-5554
```

Both mobile targets use `dev.fieldvisits.app`. This installs separately from the earlier template app. Its visits stay in the original app's sandbox.

## Try the offline workflow

1. Leave **Demo offline** selected. Tap **Log visit**, enter a shop name and choose an outcome. Optionally add a note and a photo from the camera or gallery.
2. Tap **Save visit**. After the local commit, the new visit appears at the top. The stub rejects the request. The card shows a reason and the next scheduled retry. **Retry all** bypasses the delay.
3. Force-stop the app and reopen it without uninstalling or clearing storage. Check the same visit and tap the thumbnail to enlarge it.
4. Turn on the **Demo offline** switch. It changes to **Demo online** and immediately retries outstanding visits. Confirm the synced count changes without an extra row.
5. Relaunch again. The switch starts offline each process. Previously acknowledged visits still show **Synced**.

The switch controls a local fake endpoint. Real Wi-Fi and cellular settings have no effect. The in-memory endpoint resets with the process, so a synced label records a previous acknowledgment.

## Architecture

```mermaid
flowchart LR
  Form[Log visit] -->|insert pending| Repo[Visit repository]
  Today[Today's visits] -->|local day| Repo
  Repo <--> DB[(SQLite)]
  Sync[Sync service] <-->|due rows and results| Repo
  Sync -->|upsert by stable ID| Demo[In-memory endpoint]
  Sync -->|committed changes| Today
```

- The form trims text, prevents repeat submissions and keeps inputs on save errors. Local photo files live in the app documents directory. SQLite stores the path. The stub does not upload image bytes.
- The list shows the device-local calendar day, newest first. It refreshes at midnight and on resume. Earlier unsynced visits are counted separately. Progress events update the UI without rescanning storage.
- One foreground worker scans all days in batches of 25 by stable ID. Saving, launching, resuming, a timer, manual retry and enabling the stub trigger sync. Only an acknowledgment marks a row synced. A killed request leaves durable pending or failed work.
- Endpoint attempts have a 10-second deadline. Failed attempts persist their reason and retry time. Backoff grows from 2 to 4, 8, 16 and then 30 seconds without an attempt limit. SQLite exceptions schedule a separate five-second retry. Unexpected errors stop automatic retries until another trigger.

## Verify

```sh
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub
```

**Use a disposable emulator or simulator for integration tests.** Flutter can replace or uninstall the app during testing, removing local visits. The test code uses a separate temporary SQLite database and a sample image. Run the normal command again afterward.

```sh
flutter test --no-pub integration_test/sqlite_test.dart -d emulator-5554
```

## Limitations and next steps

Delivery requires an active app. There is no remote backup, background delivery guarantee or web support. Android can recover a photo returned after process death, but unsaved text is not restored. A failed insert cleans up its copied image where possible. Termination between file copy and database commit can still leave an orphan.

For production, add a durable backend enforcing unique visit IDs, a separately tracked photo upload and reconciliation for unreferenced files. The challenge implementation was developed with Codex using the repository's existing model, storage and sync logic as a starting point.
