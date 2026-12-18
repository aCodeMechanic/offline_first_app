import 'visit.dart';

class SyncException implements Exception {
  SyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Remote endpoint contract: idempotent upsert keyed by visit id.
abstract class SyncApi {
  Future<void> upsert(Visit visit);
}

/// Local stub standing in for a server. This is simulated sync, not a real
/// network call. Its "server" store lives in memory, so it resets on restart.
class FakeSyncApi implements SyncApi {
  FakeSyncApi({
    this.online = false,
    this.latency = const Duration(milliseconds: 600),
  });

  /// When false every call fails, as if the endpoint were unreachable.
  bool online;
  Duration latency;

  /// Test hook: store the record but fail the response, simulating a lost
  /// acknowledgement.
  bool dropAck = false;

  final Map<String, Map<String, Object?>> server = {};
  int calls = 0;

  @override
  Future<void> upsert(Visit visit) async {
    calls++;
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!online) throw SyncException('Endpoint unreachable (stub offline)');
    server[visit.id] = visit.toMap(); // upsert: same id never duplicates
    if (dropAck) throw SyncException('Acknowledgement lost');
  }
}
