import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/main.dart';
import 'package:offline_first_app/sync_api.dart';
import 'package:offline_first_app/sync_service.dart';

import 'memory_repo.dart';

void main() {
  testWidgets('dark theme, empty day and local save before acknowledgement', (
    t,
  ) async {
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    final repo = MemoryRepo();
    final api = FakeSyncApi(latency: const Duration(seconds: 3));
    final sync = SyncService(repo, api);
    await t.pumpWidget(FieldVisitApp(repo: repo, api: api, sync: sync));
    await t.pumpAndSettle();
    expect(find.text('No visits yet'), findsOneWidget);
    expect(
      Theme.of(t.element(find.byType(Scaffold))).brightness,
      Brightness.dark,
    );
    await t.tap(find.text('Log visit'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('shopField')), '  Grove  ');
    await t.tap(find.text('Shop closed'));
    await t.pump();
    await t.tap(find.byKey(const Key('saveButton')));
    await t.pumpAndSettle();
    expect(repo.rows.values.single.shopName, 'Grove');
    expect(find.text('Grove'), findsOneWidget);
    expect(find.text('Syncing'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('Sync failed · Will retry'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
