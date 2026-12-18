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
  @override
  Future<List<Visit>> unsynced() async =>
      rows.values.where((v) => v.status != SyncStatus.synced).toList();
}
