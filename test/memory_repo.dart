import 'package:offline_first_app/visit.dart';
import 'package:offline_first_app/visit_repository.dart';

/// In-memory repository with the same contract as the SQLite one.
class MemoryRepo implements VisitRepository {
  final Map<String, Visit> rows = {};
  @override
  Future<void> insert(Visit v) async {
    if (rows.containsKey(v.id)) throw StateError('duplicate id');
    rows[v.id] = v;
  }

  @override
  Future<void> update(Visit v) async => rows[v.id] = v;
  @override
  Future<List<Visit>> visitsBetween(DateTime s, DateTime e) async => rows.values
      .where((v) => !v.createdAt.isBefore(s) && v.createdAt.isBefore(e))
      .toList();

  Iterable<Visit> get pending =>
      rows.values.where((v) => v.status != SyncStatus.synced);
  @override
  Future<List<Visit>> unsynced({
    String? afterId,
    DateTime? dueBy,
    int limit = 25,
  }) async {
    final result =
        pending
            .where(
              (v) =>
                  (afterId == null || v.id.compareTo(afterId) > 0) &&
                  (dueBy == null ||
                      v.nextAttemptAt == null ||
                      !v.nextAttemptAt!.isAfter(dueBy)),
            )
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    return result.take(limit).toList();
  }

  @override
  Future<int> waitingBefore(DateTime start) async =>
      pending.where((v) => v.createdAt.isBefore(start)).length;
  @override
  Future<DateTime?> nextDue() async {
    if (pending.isEmpty) return null;
    return pending
        .map((v) => v.nextAttemptAt ?? DateTime.fromMillisecondsSinceEpoch(0))
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }
}
