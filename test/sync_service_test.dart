import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_first_app/sync_api.dart';
import 'package:offline_first_app/sync_service.dart';
import 'package:offline_first_app/visit.dart';

import 'memory_repo.dart';

/// Counts calls and can hold them open to test overlap.
class GatedApi implements SyncApi {
  int calls = 0;
  int active = 0;
  int maxActive = 0;
  final gate = Completer<void>();
  @override
  Future<void> upsert(Visit visit, {required Duration timeout}) async {
    calls++;
    active++;
    maxActive = active > maxActive ? active : maxActive;
    await gate.future.timeout(timeout);
    active--;
  }
}

Visit visit(String id, DateTime at) => Visit(
  id: id,
  shopName: 'Shop $id',
  outcome: outcomes.first,
  note: '',
  createdAt: at,
);

void main() {
  late MemoryRepo repo;
  late DateTime now;
  setUp(() {
    repo = MemoryRepo();
    now = DateTime(2026, 12, 18, 10);
  });

  test(
    'failure keeps record, schedules backoff; retry syncs same id once',
    () async {
      final api = FakeSyncApi(online: false, latency: Duration.zero);
      final sync = SyncService(repo, api, clock: () => now);
      await repo.insert(visit('a', now));

      await sync.sync();
      var v = repo.rows['a']!;
      expect(v.status, SyncStatus.failed);
      expect(v.attempts, 1);
      expect(v.nextAttemptAt, now.add(const Duration(seconds: 2)));
      expect(api.server, isEmpty);

      // Not yet due: a normal pass must not call the API again.
      await sync.sync();
      expect(api.calls, 1);

      // Second failure doubles the delay.
      now = now.add(const Duration(seconds: 2));
      await sync.sync();
      v = repo.rows['a']!;
      expect(v.attempts, 2);
      expect(v.nextAttemptAt, now.add(const Duration(seconds: 4)));

      // Endpoint recovers; manual retry bypasses the delay.
      api.online = true;
      await sync.sync(force: true);
      expect(repo.rows['a']!.status, SyncStatus.synced);
      expect(repo.rows.length, 1);
      expect(api.server.keys, ['a']);
      sync.dispose();
    },
  );

  test(
    'lost acknowledgement: retry reuses the id, server has no duplicate',
    () async {
      final api = FakeSyncApi(online: true, latency: Duration.zero)
        ..dropAck = true;
      final sync = SyncService(repo, api, clock: () => now);
      await repo.insert(visit('b', now));

      await sync.sync();
      expect(repo.rows['b']!.status, SyncStatus.failed);
      expect(api.server.keys, ['b']); // server stored it anyway

      api.dropAck = false;
      await sync.sync(force: true);
      expect(repo.rows['b']!.status, SyncStatus.synced);
      expect(api.server.length, 1);
      expect(api.calls, 2);
      sync.dispose();
    },
  );

  test('concurrent triggers never send overlapping requests', () async {
    final api = GatedApi();
    final sync = SyncService(repo, api, clock: () => now);
    await repo.insert(visit('c', now));

    final runs = [sync.sync(), sync.sync(), sync.sync(force: true)];
    await Future<void>.delayed(Duration.zero);
    api.gate.complete();
    await Future.wait(runs);

    expect(api.maxActive, 1);
    expect(api.calls, 1); // queued rerun found nothing left to send
    expect(repo.rows['c']!.status, SyncStatus.synced);
    sync.dispose();
  });

  test('older unsynced visits are synced too, not only today', () async {
    final api = FakeSyncApi(online: true, latency: Duration.zero);
    final sync = SyncService(repo, api, clock: () => now);
    await repo.insert(visit('old', now.subtract(const Duration(days: 3))));
    await repo.insert(visit('new', now));

    await sync.sync();
    expect(api.server.keys.toSet(), {'old', 'new'});
    sync.dispose();
  });

  test('timeout counts as failure', () async {
    final api = FakeSyncApi(online: true, latency: const Duration(seconds: 1));
    final sync = SyncService(
      repo,
      api,
      clock: () => now,
      timeout: const Duration(milliseconds: 10),
    );
    await repo.insert(visit('t', now));
    await sync.sync();
    expect(repo.rows['t']!.status, SyncStatus.failed);
    expect(repo.rows['t']!.lastError, 'Timed out');
    sync.dispose();
  });

  test('backoff is capped at 30 seconds', () {
    expect([1, 2, 3, 4, 5, 9].map((a) => SyncService.backoff(a).inSeconds), [
      2,
      4,
      8,
      16,
      30,
      30,
    ]);
  });

  test(
    'worker restart respects persisted delay and clears error after ack',
    () async {
      final api = FakeSyncApi(latency: Duration.zero);
      await repo.insert(visit('restart', now));
      final first = SyncService(repo, api, clock: () => now);
      await first.sync();
      first.dispose();
      final stored = Visit.fromMap(repo.rows.values.single.toMap());
      final reopened = MemoryRepo();
      await reopened.insert(stored);
      api.online = true;
      final second = SyncService(reopened, api, clock: () => now);
      addTearDown(second.dispose);
      await second.sync();
      expect(api.calls, 1);
      now = stored.nextAttemptAt!;
      await second.sync();
      final result = reopened.rows.values.single;
      expect(result.status, SyncStatus.synced);
      expect(result.lastError, isNull);
      expect(result.nextAttemptAt, isNull);
    },
  );

  test('timed-out stub cannot write after its deadline', () async {
    final api = FakeSyncApi(
      online: true,
      latency: const Duration(milliseconds: 30),
    );
    await expectLater(
      api.upsert(visit('late', now), timeout: const Duration(milliseconds: 5)),
      throwsA(isA<TimeoutException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(api.server, isEmpty);
  });
}
