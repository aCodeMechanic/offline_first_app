# Project memory
- Hardening completed locally on codex/field-visits. No commit, push or publication. Earlier branch and history preserved. Stale staged setup template backed up at /tmp/field-visits-original-staged-README.md and unstaged.
- Flutter 3.47.1, Dart 3.13.1 via FVM. Mobile ID dev.fieldvisits.app. Earlier template installs have separate data. SQLite v1 visits.db, 128-bit random IDs and persistent retry metadata.
- Material 3 system themes. Demo offline switch starts off. Enable for immediate recovery or use Retry all after failures. Single worker processes all dates in 25-row batches. Photos stay local. Android picker recovery restores images only.
- Current results in TEST_PLAN.md. Android 16 emulator-5554 and iPhone 16 iOS 18.6 simulator passed both integration tests. Use a disposable test target because Flutter integration runs can clear the installed app. Android emulator left on the normal app with two synced sample visits.
- README, screenshots and docs/demo.mp4 reflect the current UI. Review before any publishing.
