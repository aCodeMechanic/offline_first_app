import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'visit.dart';

/// Local source of truth. Small interface so sync logic can be tested with an
/// in-memory implementation.
abstract class VisitRepository {
  Future<void> insert(Visit visit);
  Future<void> update(Visit visit);
  Future<List<Visit>> visitsBetween(DateTime start, DateTime end);
  Future<List<Visit>> unsynced();
}

class SqliteVisitRepository implements VisitRepository {
  SqliteVisitRepository._(this._db);
  final Database _db;

  static Future<SqliteVisitRepository> open() async {
    final path = p.join(await getDatabasesPath(), 'visits.db');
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

  @override
  Future<List<Visit>> unsynced() async {
    final rows = await _db.query(
      'visits',
      where: 'status != ?',
      whereArgs: [SyncStatus.synced.name],
      orderBy: 'created_at ASC',
    );
    return rows.map(Visit.fromMap).toList();
  }
}
