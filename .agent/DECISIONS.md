# Architecture decisions
All decisions below are proposed, not yet validated. Record accepted/rejected alternatives and reasons as work progresses.
| Decision | Rationale | Trade-off |
|---|---|---|
| Flutter mobile | Fast cross-platform implementation | Native background sync deferred |
| SQLite | Durable structured visits and retry metadata | Plugin setup required |
| ChangeNotifier | Small state surface | Less structure than Bloc for larger apps |
| Local-first writes | Offline usability and durability | Eventual remote consistency |
| Injectable fake API | Reproducible failure/recovery without server | Not production networking |
| Single foreground worker | Avoid concurrent duplicate attempts | No sync while app terminated |
| Stable UUID | Enables idempotent remote upsert | Real server must enforce uniqueness |
## New decision template
Context / alternatives / choice / reason / consequence / verification.
