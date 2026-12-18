import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/visit.dart';
import 'package:offline_first_app/visit_repository.dart';

import 'memory_repo.dart';

void main() {
  test('local day includes midnight and excludes both adjacent days', () async {
    final repo = MemoryRepo();
    for (final day in [30, 31, 32]) {
      final visit = Visit(
        id: '$day',
        shopName: 'Shop',
        outcome: outcomes.first,
        note: '',
        createdAt: DateTime(2026, 12, day),
      );
      await repo.insert(Visit.fromMap(visit.toMap()));
    }
    final today = await repo.visitsOn(DateTime(2026, 12, 31, 14));
    expect(today.single.id, '31');
    expect(today.single.status, SyncStatus.pending);
    expect(await repo.unsynced(), hasLength(3));
  });
}
