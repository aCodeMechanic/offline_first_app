import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/sync_api.dart';
import 'package:offline_first_app/sync_service.dart';
import 'package:offline_first_app/visit.dart';
import 'package:sqflite/sqflite.dart';

import 'memory_repo.dart';

class _DiskError extends Fake implements DatabaseException {}

class _FaultRepo extends MemoryRepo {
  Object? fault;
  @override
  Future<void> update(Visit v) async {
    if (fault != null) throw fault!;
    await super.update(v);
  }
}

class _Mixed extends FakeSyncApi {
  _Mixed() : super(online: true, latency: Duration.zero);
  @override
  Future<void> upsert(Visit v, {required Duration timeout}) async {
    if (v.id == '05') throw SyncException('Temporary outage');
    await super.upsert(v, timeout: timeout);
  }
}

Visit item(String id) => Visit(
  id: id,
  shopName: id,
  outcome: outcomes.first,
  note: '',
  createdAt: DateTime(2026),
);
void main() {
  testWidgets('timer retries without a manual trigger only when due', (
    t,
  ) async {
    final repo = MemoryRepo();
    final api = FakeSyncApi(latency: Duration.zero);
    final sync = SyncService(repo, api, clock: t.binding.clock.now);
    addTearDown(sync.dispose);
    await repo.insert(item('a'));
    await sync.sync();
    api.online = true;
    await t.pump(const Duration(milliseconds: 1999));
    expect(api.calls, 1);
    await t.pump(const Duration(milliseconds: 1));
    expect(api.calls, 2);
    expect(repo.rows['a']!.status, SyncStatus.synced);
  });
  testWidgets('storage error retains row and schedules a safe retry', (
    t,
  ) async {
    final repo = _FaultRepo()..fault = _DiskError();
    final api = FakeSyncApi(online: true, latency: Duration.zero);
    final sync = SyncService(repo, api, clock: t.binding.clock.now);
    addTearDown(sync.dispose);
    await repo.insert(item('a'));
    await sync.sync();
    expect(sync.issue, SyncIssue.storage);
    expect(repo.rows['a']!.status, SyncStatus.pending);
    repo.fault = null;
    await t.pump(const Duration(seconds: 5));
    expect(sync.issue, isNull);
    expect(api.server.length, 1);
    expect(repo.rows['a']!.status, SyncStatus.synced);
  });
  testWidgets('unexpected error is surfaced and does not loop', (t) async {
    final repo = _FaultRepo()..fault = StateError('unexpected');
    final api = FakeSyncApi(online: true, latency: Duration.zero);
    final sync = SyncService(repo, api);
    addTearDown(sync.dispose);
    await repo.insert(item('a'));
    await sync.sync();
    expect(sync.issue, SyncIssue.unexpected);
    await t.pump(const Duration(minutes: 1));
    expect(api.calls, 1);
  });
  test('mixed results across three pages never skip a visit', () async {
    final repo = MemoryRepo();
    for (int i = 0; i < 52; i++) {
      await repo.insert(item(i.toString().padLeft(2, '0')));
    }
    final api = _Mixed();
    final sync = SyncService(repo, api);
    addTearDown(sync.dispose);
    await sync.sync(force: true);
    expect(api.server.length, 51);
    expect((await repo.unsynced()).single.id, '05');
    expect(repo.rows['05']!.attempts, 1);
  });
}
