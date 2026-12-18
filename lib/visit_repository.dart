import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'visit.dart';

/// Local source of truth. Small interface so sync logic can be tested with an
/// in-memory implementation.
abstract class VisitRepository {
  Future<void> insert(Visit visit);
  Future<void> update(Visit visit);
  Future<List<Visit>> visitsBetween(DateTime start, DateTime end);
  Future<List<Visit>> unsynced({
    String? afterId,
    DateTime? dueBy,
    int limit = 25,
  });
  Future<DateTime?> nextDue();
  Future<int> waitingBefore(DateTime start);
}

class SqliteVisitRepository implements VisitRepository {
  SqliteVisitRepository._(this._db);
  final Database _db;

  static Future<SqliteVisitRepository> open({
    String fileName = "visits.db",
  }) async {
    final path = p.join(await getDatabasesPath(), fileName);
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE visits(
          id TEXT PRIMARY KEY,
          shop_name TEXT NOT NULL,
          outcome TEXT NOT NULL,
          note TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          photo_path TEXT,
          status TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          next_attempt_at INTEGER,
          last_error TEXT
        )'''),
    );
    return SqliteVisitRepository._(db);
  }

  // One INSERT carries the visit and its initial pending status: atomic.
  @override
  Future<void> insert(Visit visit) => _db.insert(
    'visits',
    visit.toMap(),
    conflictAlgorithm: ConflictAlgorithm.abort,
  );

  @override
  Future<void> update(Visit visit) => _db.update(
    'visits',
    visit.toMap(),
    where: 'id = ?',
    whereArgs: [visit.id],
  );

  @override
  Future<List<Visit>> visitsBetween(DateTime start, DateTime end) async {
    final rows = await _db.query(
      'visits',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'created_at DESC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  Future<void> close() => _db.close();

  @override
  Future<List<Visit>> unsynced({
    String? afterId,
    DateTime? dueBy,
    int limit = 25,
  }) async {
    // A stable cursor avoids skipping rows as successful uploads leave the queue.
    final rows = await _db.query(
      'visits',
      where: [
        'status != ?',
        if (afterId != null) 'id > ?',
        if (dueBy != null) '(next_attempt_at IS NULL OR next_attempt_at <= ?)',
      ].join(' AND '),
      whereArgs: [
        SyncStatus.synced.name,
        ?afterId,
        ?dueBy?.millisecondsSinceEpoch,
      ],
      orderBy: 'id',
      limit: limit,
    );
    return rows.map(Visit.fromMap).toList();
  }

  @override
  Future<DateTime?> nextDue() async {
    final result = await _db.rawQuery(
      'SELECT MIN(COALESCE(next_attempt_at,0)) FROM visits WHERE status != ?',
      [SyncStatus.synced.name],
    );
    final value = Sqflite.firstIntValue(result);
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  @override
  Future<int> waitingBefore(DateTime start) async =>
      Sqflite.firstIntValue(
        await _db.rawQuery(
          'SELECT COUNT(*) FROM visits WHERE status != ? AND created_at < ?',
          [SyncStatus.synced.name, start.millisecondsSinceEpoch],
        ),
      ) ??
      0;
}

extension LocalVisits on VisitRepository {
  Future<List<Visit>> visitsOn(DateTime date) => visitsBetween(
    DateTime(date.year, date.month, date.day),
    DateTime(date.year, date.month, date.day + 1),
  );
}
