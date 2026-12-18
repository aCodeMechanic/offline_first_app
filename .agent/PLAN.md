# Implementation plan — approved
| Minutes | Milestone | Exit criterion |
|---|---|---|
| 0–5 | Inspect SDK/repo/device; challenge plan | Agreed minimal design |
| 5–15 | Model, SQLite, repository | Save/read durable records |
| 15–30 | List and form | Validated local save and visible status |
| 30–42 | Fake API, sync, retry | Failure/recovery demonstration |
| 42–50 | Tests and manual checks | Actual results recorded |
| 50–57 | README and cleanup | Reproducible run instructions |
| 57–60 | Final review | Honest handoff and buffer |
If behind schedule, cut photos, recording, polish and nonessential refactors first. Preserve core. Ask before changing scope. Track elapsed time with human-provided time or observed timestamps; do not invent it.

## Approved rebuild outcome
Option A approved with all stretches. Core, camera/gallery, sync tests and updated recording implemented. See TEST_PLAN.md for actual coverage. Publication remains subject to separate approval.

## Hardening pass
Completed sync error classification, actual timer test, SQLite device tests, visible demo switch, responsive Material 3 presentation, form and photo recovery, mobile branding, queue batching and submission documentation. See TEST_PLAN.md for checks and remaining limits.
