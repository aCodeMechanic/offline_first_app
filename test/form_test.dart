import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/log_visit_screen.dart';
import 'package:offline_first_app/sync_api.dart';
import 'package:offline_first_app/sync_service.dart';

import 'package:offline_first_app/visit.dart';

import 'memory_repo.dart';

class BlockedRepo extends MemoryRepo {
  int writes = 0;
  final gate = Completer<void>();
  @override
  Future<void> insert(Visit v) async {
    writes++;
    await gate.future;
    throw StateError('disk full');
  }
}

void main() {
  testWidgets('form rejects blank shop name and missing outcome', (t) async {
    final repo = MemoryRepo();
    final sync = SyncService(repo, FakeSyncApi(latency: Duration.zero));
    await t.pumpWidget(
      MaterialApp(
        home: LogVisitScreen(repo: repo, sync: sync),
      ),
    );

    await t.enterText(find.byKey(const Key('shopField')), '   ');
    await t.tap(find.byKey(const Key('saveButton')));
    await t.pump();

    expect(find.text('Shop name is required'), findsOneWidget);
    expect(find.text('Choose an outcome'), findsOneWidget);
    expect(repo.rows, isEmpty);
    sync.dispose();
  });

  testWidgets(
    'a blocked save ignores extra taps and retains input on failure',
    (t) async {
      final repo = BlockedRepo();
      final sync = SyncService(repo, FakeSyncApi());
      addTearDown(sync.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: LogVisitScreen(repo: repo, sync: sync),
        ),
      );
      await t.enterText(find.byKey(const Key('shopField')), 'Orchard');
      await t.tap(find.text('Successful'));
      await t.pump();
      final save = find.byKey(const Key('saveButton'));
      await t.tap(save);
      await t.tap(save);
      await t.pump();
      expect(repo.writes, 1);
      repo.gate.complete();
      await t.pumpAndSettle();
      expect(find.textContaining('Could not save'), findsOneWidget);
      expect(find.text('Orchard'), findsOneWidget);
      expect(
        t
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Successful'))
            .selected,
        isTrue,
      );
      expect(t.widget<FilledButton>(save).enabled, isTrue);
    },
  );
}
