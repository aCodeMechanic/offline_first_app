import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:offline_first_app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:offline_first_app/visit.dart';
import 'package:offline_first_app/visit_repository.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'SQLite preserves pending, failed and synced visits across reopen',
    (tester) async {
      final name = 'test-${newVisitId()}.db';
      final path = p.join(await getDatabasesPath(), name);
      var db = await SqliteVisitRepository.open(fileName: name);
      addTearDown(() async {
        await db.close();
        await deleteDatabase(path);
      });
      final day = DateTime(2026, 12, 19);
      final visit = Visit(
        id: 'a',
        shopName: 'Grove',
        outcome: outcomes.first,
        note: 'Order',
        createdAt: day,
        photoPath: 'photos/a.jpg',
      );
      await db.insert(visit);
      await db.insert(
        Visit(
          id: 'b',
          shopName: 'Late',
          outcome: outcomes.last,
          note: '',
          createdAt: day.add(const Duration(minutes: 2)),
        ),
      );
      await db.close();
      db = await SqliteVisitRepository.open(fileName: name);
      expect((await db.visitsOn(day)).map((v) => v.id), ['b', 'a']);
      expect((await db.unsynced(limit: 1)).single.toMap(), visit.toMap());
      expect((await db.unsynced(afterId: 'a')).single.id, 'b');
      final failed = visit.copyWith(
        status: SyncStatus.failed,
        attempts: 1,
        lastError: 'Offline',
        nextAttemptAt: day.add(const Duration(seconds: 2)),
      );
      await db.update(failed);
      await db.close();
      db = await SqliteVisitRepository.open(fileName: name);
      expect((await db.unsynced()).first.toMap(), failed.toMap());
      expect((await db.unsynced(dueBy: day)).single.id, 'b');
      expect(await db.waitingBefore(DateTime(2026, 12, 20)), 2);
      for (final v in await db.unsynced()) {
        await db.update(v.copyWith(status: SyncStatus.synced));
      }
      await db.close();
      db = await SqliteVisitRepository.open(fileName: name);
      expect(await db.nextDue(), isNull);
      expect(await db.unsynced(), isEmpty);
      expect((await db.visitsOn(day)).length, 2);
    },
  );

  testWidgets(
    'recovered picker photo, offline save, manual retry and online acknowledgement',
    (t) async {
      final name = 'test-${newVisitId()}.db';
      final path = p.join(await getDatabasesPath(), name);
      final db = await SqliteVisitRepository.open(fileName: name);
      final temp = await Directory.systemTemp.createTemp('field-pick');
      final pick = File(p.join(temp.path, 'test.png'));
      await pick.writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
      addTearDown(() async {
        for (final v in await db.visitsOn(DateTime.now())) {
          if (v.photoPath != null) await File(v.photoPath!).delete();
        }
        await temp.delete(recursive: true);
        await db.close();
        await deleteDatabase(path);
      });
      await t.pumpWidget(
        Startup(open: () async => db, recover: () async => pick.path),
      );
      Future<void> waitFor(Finder finder) async {
        for (var i = 0; i < 80 && finder.evaluate().isEmpty; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(finder, findsOneWidget);
      }

      await waitFor(find.textContaining('Photo recovered'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('shopField')), '  Elm  ');
      await t.tap(find.text('Successful'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('saveButton')));
      await waitFor(find.text('Sync failed · Will retry'));
      final local = (await db.unsynced()).single;
      expect(local.shopName, 'Elm');
      expect(local.photoPath, isNot(pick.path));
      expect(
        await File(local.photoPath!).readAsBytes(),
        await pick.readAsBytes(),
      );
      await t.tap(find.text('Retry all'));
      await waitFor(find.text('Syncing'));
      await waitFor(find.text('Sync failed · Will retry'));
      expect((await db.unsynced()).single.attempts, greaterThan(1));
      await t.tap(find.byKey(const Key('demoSwitch')));
      for (var i = 0; i < 60 && (await db.unsynced()).isNotEmpty; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final saved = (await db.visitsOn(DateTime.now())).single;
      expect(saved.id, local.id);
      expect(saved.status, SyncStatus.synced);
      await t.pumpWidget(const SizedBox());
    },
  );
}
