import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/main.dart';
import 'package:offline_first_app/sync_api.dart';
import 'package:offline_first_app/sync_service.dart';
import 'package:offline_first_app/today_visits_screen.dart';
import 'package:offline_first_app/visit.dart';

import 'memory_repo.dart';

void main() {
  testWidgets('initialization failure has a working retry', (t) async {
    int attempts = 0;
    await t.pumpWidget(
      Startup(
        open: () async {
          if (++attempts == 1) throw StateError('locked');
          return MemoryRepo();
        },
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('No visits yet'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('dirty form supports cancel and confirm discard', (t) async {
    await t.pumpWidget(Startup(open: () async => MemoryRepo()));
    await t.pumpAndSettle();
    await t.tap(find.text('Log visit'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('shopField')), 'Draft');
    await t.pump();
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Keep editing'));
    await t.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect(find.text('No visits yet'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('midnight rolls the day and resume recovers earlier work', (
    t,
  ) async {
    final repo = MemoryRepo();
    final api = FakeSyncApi(latency: Duration.zero);
    var now = DateTime(2026, 12, 31, 23, 59, 59);
    await repo.insert(
      Visit(
        id: 'a',
        shopName: 'Evening',
        outcome: outcomes.first,
        note: '',
        createdAt: now,
      ),
    );
    final sync = SyncService(repo, api, clock: () => now);
    addTearDown(sync.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: TodayScreen(repo: repo, sync: sync, api: api, clock: () => now),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Evening'), findsOneWidget);
    now = DateTime(2027);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('No visits yet'), findsOneWidget);
    expect(find.textContaining('Waiting from earlier days'), findsOneWidget);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    api.online = true;
    now = now.add(const Duration(minutes: 2));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pumpAndSettle();
    expect(api.calls, 2);
    expect(repo.rows['a']!.status, SyncStatus.synced);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'narrow device at double text scale supports retry and demo switch',
    (t) async {
      t.view.physicalSize = const Size(320, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = MemoryRepo();
      final api = FakeSyncApi(latency: Duration.zero);
      await repo.insert(
        Visit(
          id: 'a',
          shopName: 'Morning',
          outcome: outcomes.first,
          note: '',
          createdAt: DateTime.now(),
        ),
      );
      await t.pumpWidget(
        FieldVisitApp(repo: repo, api: api, sync: SyncService(repo, api)),
      );
      await t.pumpAndSettle();
      await Scrollable.ensureVisible(
        t.element(find.text('Retry all')),
        alignment: 0.45,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Retry all'));
      await t.pumpAndSettle();
      expect(api.calls, 2);
      await t.tap(find.byKey(const Key('demoSwitch')));
      await t.pumpAndSettle();
      expect(repo.rows['a']!.status, SyncStatus.synced);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    },
  );
}
