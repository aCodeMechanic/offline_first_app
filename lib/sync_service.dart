import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'sync_api.dart';
import 'visit.dart';
import 'visit_repository.dart';

/// Single foreground sync worker with capped exponential backoff
/// (2, 4, 8, 16, 30, 30... seconds). Retry metadata is persisted, so pending
/// work is recovered on the next start. No background sync while terminated.
class SyncService extends ChangeNotifier {
  SyncService(
    this._repo,
    this._api, {
    DateTime Function()? clock,
    this.timeout = const Duration(seconds: 10),
  }) : _clock = clock ?? DateTime.now;

  final VisitRepository _repo;
  final SyncApi _api;
  final DateTime Function() _clock;
  final Duration timeout;

  /// Ids currently being sent (shown as "Syncing", never persisted).
  final Set<String> inFlight = {};

  Future<void>? _running;
  bool _rerun = false;
  bool _rerunForce = false;
  Timer? _timer;
  bool _disposed = false;

  static Duration backoff(int attempts) =>
      Duration(seconds: min(1 << min(attempts, 5), 30));

  /// Safe to call from any trigger. If a pass is already running, another
  /// pass is queued instead of starting a concurrent one. [force] ignores the
  /// backoff delay (manual retry).
  Future<void> sync({bool force = false}) {
    if (_disposed) return Future.value();
    if (_running != null) {
      _rerun = true;
      _rerunForce |= force;
      return _running!;
    }
    _timer?.cancel();
    final run = _loop(force).whenComplete(() {
      _running = null;
      _scheduleNext();
    });
    _running = run;
    return run;
  }

  Future<void> _loop(bool force) async {
    var f = force;
    do {
      _rerun = false;
      await _pass(f);
      f = _rerunForce;
      _rerunForce = false;
    } while (_rerun && !_disposed);
  }

  Future<void> _pass(bool force) async {
    final now = _clock();
    final due = (await _repo.unsynced()).where(
      (v) => force || v.nextAttemptAt == null || !v.nextAttemptAt!.isAfter(now),
    );
    for (final visit in due) {
      if (_disposed) return;
      inFlight.add(visit.id);
      _notify();
      try {
        await _api.upsert(visit).timeout(timeout);
        await _repo.update(visit.copyWith(status: SyncStatus.synced));
      } catch (e) {
        final attempts = visit.attempts + 1;
        await _repo.update(
          visit.copyWith(
            status: SyncStatus.failed,
            attempts: attempts,
            nextAttemptAt: _clock().add(backoff(attempts)),
            lastError: e is TimeoutException ? 'Timed out' : e.toString(),
          ),
        );
      } finally {
        inFlight.remove(visit.id);
        _notify();
      }
    }
  }

  Future<void> _scheduleNext() async {
    if (_disposed) return;
    final pending = await _repo.unsynced();
    if (pending.isEmpty || _disposed || _running != null) return;
    final now = _clock();
    final next = pending
        .map((v) => v.nextAttemptAt ?? now)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    var delay = next.difference(now);
    if (delay < const Duration(seconds: 1)) delay = const Duration(seconds: 1);
    _timer?.cancel();
    _timer = Timer(delay, sync);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Lets screens reload after a local write.
  void changed() => _notify();

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
