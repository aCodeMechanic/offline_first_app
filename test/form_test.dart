import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/screens.dart';
import 'package:offline_first_app/sync_api.dart';
import 'package:offline_first_app/sync_service.dart';

import 'memory_repo.dart';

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
}
