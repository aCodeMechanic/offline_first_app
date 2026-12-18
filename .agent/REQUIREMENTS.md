# Field Visit App — Requirements
## Problem
A field agent visits shops with intermittent connectivity. They must log visits and see today's visits without losing records when connectivity drops.
## Core (mandatory)
- Exactly two main screens: today's visits and log visit form (shop name, outcome, note).
- Save visits on device; records survive app restarts.
- Show each visit's sync status; sync to a fake endpoint or local stub and retry failures.
## Optional stretches
- Shop-front photo per visit.
- Automated sync/retry test (prioritize this stretch).
- Short app recording linked in README.
## Submission constraints
Use Codex; aim for about one hour. Submit partial work honestly if time runs out. Public Git repository, no secrets or employer code. Emulator is sufficient. README explains running and next steps. Good submissions run with one command after prerequisites, include a test or two, are understandable and identify one thing to change.
## Proposed acceptance criteria (implementation choices)
- Trim and require shop name; require outcome; note optional. Suggested outcomes: Successful, Follow-up needed, Shop closed, Not interested.
- Today's list uses device-local calendar day, newest first; prior days remain stored and eligible for sync.
- Commit local save before reporting success; prevent repeated taps during save. On database error show an actionable error and retain form input.
- Pending/failed/synced status is durable and visible. Sync failure never deletes a visit. Retry on app start/resume, scheduled foreground retry and manual retry; no background guarantee.
- Stable visit ID is reused across retries. Sync stub can deterministically fail and recover; document how to demonstrate it. Do not imply real network sync.
- Empty state, validation, save feedback and readable status labels are present.
