import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:sqflite/sqflite.dart';

import 'sync_api.dart';
import 'visit.dart';
import 'visit_repository.dart';

enum SyncIssue { storage, unexpected }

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
    final run = _run(force).whenComplete(() {
      _running = null;
      if (_rerun && !_disposed) {
        final forced = _rerunForce;
        _rerunForce = false;
        sync(force: forced);
      }
    });
    _running = run;
    return run;
  }

  SyncIssue? issue;
  Visit? lastUpdate;
  int revision = 0;

  Future<void> _run(bool force) async {
    if (issue != null) {
      issue = null;
      _notify();
    }
    try {
      await _loop(force);
      if (!_disposed) await _scheduleNext();
    } on DatabaseException catch (error) {
      if (_disposed) return;
      debugPrint('Sync database failure: ${error.runtimeType}');
      issue = SyncIssue.storage;
      _timer = Timer(const Duration(seconds: 5), sync);
      _notify();
    } catch (error, stack) {
      if (_disposed) return;
      // Avoid an automatic retry loop for programming errors.
      issue = SyncIssue.unexpected;
      debugPrint('Unexpected sync failure: ${error.runtimeType}\n$stack');
      _notify();
    }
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
    final cutoff = force ? null : _clock();
    String? cursor;
    const pageSize = 25;
    while (!_disposed) {
      final page = await _repo.unsynced(
        afterId: cursor,
        dueBy: cutoff,
        limit: pageSize,
      );
      for (final visit in page) {
        if (_disposed) return;
        inFlight.add(visit.id);
        _notify();
        try {
          final result = await _send(visit);
          await _repo.update(result);
          lastUpdate = result;
          revision++;
        } finally {
          inFlight.remove(visit.id);
          _notify();
        }
      }
      if (page.length < pageSize) return;
      cursor = page.last.id;
    }
  }

  Future<Visit> _send(Visit visit) async {
    try {
      await _api.upsert(visit, timeout: timeout);
      return visit.copyWith(status: SyncStatus.synced);
    } on TimeoutException {
      return _failed(visit, 'Timed out');
    } on SyncException catch (e) {
      return _failed(visit, e.message);
    }
  }

  Visit _failed(Visit visit, String reason) {
    final attempts = visit.attempts + 1;
    return visit.copyWith(
      status: SyncStatus.failed,
      attempts: attempts,
      nextAttemptAt: _clock().add(backoff(attempts)),
      lastError: reason,
    );
  }

  Future<void> _scheduleNext() async {
    final next = await _repo.nextDue();
    if (next == null || _disposed || _rerun) return;
    var delay = next.difference(_clock());
    if (delay < const Duration(seconds: 1)) delay = const Duration(seconds: 1);
    _timer?.cancel();
    _timer = Timer(delay, sync);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Lets screens reload after a local write.
  void changed() {
    lastUpdate = null;
    revision++;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
