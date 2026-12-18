import 'dart:async';

import 'package:flutter/material.dart';

import 'log_visit_screen.dart';
import 'sync_api.dart';
import 'sync_service.dart';
import 'visit.dart';
import 'visit_card.dart';
import 'visit_repository.dart';
import 'visit_summary.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.repo,
    required this.api,
    required this.sync,
    this.clock,
    this.recoveredPhoto,
  });
  final VisitRepository repo;
  final FakeSyncApi api;
  final SyncService sync;
  final DateTime Function()? clock;
  final String? recoveredPhoto;
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  List<Visit>? _visits;
  int _earlier = 0;
  Timer? _midnight;
  late final AppLifecycleListener _listener;
  int _generation = 0;
  int _revision = 0;
  bool _error = false;
  late DateTime _day;
  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    widget.sync.addListener(_onSync);
    _listener = AppLifecycleListener(onResume: _refreshDay);
    _refreshDay();
    if (widget.recoveredPhoto != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openForm(photo: widget.recoveredPhoto);
      });
    }
  }

  void _refreshDay() {
    _midnight?.cancel();
    final now = _now;
    _day = DateUtils.dateOnly(now);
    _midnight = Timer(
      DateUtils.addDaysToDate(_day, 1).difference(now),
      _refreshDay,
    );
    _load();
    widget.sync.sync();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _listener.dispose();
    widget.sync.removeListener(_onSync);
    super.dispose();
  }

  void _onSync() {
    final sync = widget.sync;
    if (_revision != sync.revision) {
      _revision = sync.revision;
      final updated = sync.lastUpdate;
      if (updated == null || _visits == null || _error) {
        _load();
        return;
      }
      // Only apply committed rows. No database scans on progress notifications.
      final index = _visits!.indexWhere((v) => v.id == updated.id);
      if (index >= 0) {
        _visits![index] = updated;
      } else if (updated.createdAt.isBefore(_day) &&
          updated.status == SyncStatus.synced &&
          _earlier > 0) {
        _earlier--;
      }
    }
    setState(() {});
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final revision = widget.sync.revision;
    try {
      final visits = await widget.repo.visitsOn(_day);
      final earlier = await widget.repo.waitingBefore(_day);
      if (!mounted || generation != _generation) return;
      if (revision != widget.sync.revision) {
        await _load();
        return;
      }
      setState(() {
        _visits = visits;
        _earlier = earlier;
        _error = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _error = true);
    }
  }

  Future<void> _openForm({String? photo}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogVisitScreen(
          repo: widget.repo,
          sync: widget.sync,
          initialPhoto: photo,
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Visit saved on this device')),
      );
    }
  }

  void _toggle(bool value) {
    setState(() => widget.api.online = value);
    if (value) widget.sync.sync(force: true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final online = widget.api.online;
    final compact =
        MediaQuery.textScalerOf(context).scale(16) > 21 ||
        MediaQuery.sizeOf(context).width < 355;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: compact ? 88 : 60,
        titleSpacing: 16,
        title: Row(
          children: [
            Icon(Icons.where_to_vote_rounded, color: colors.primary, size: 30),
            if (!compact) ...[
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Field Visits',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
            if (compact) const SizedBox(width: 8),
            Flexible(
              fit: FlexFit.tight,
              child: Text(
                'Demo ${online ? "online" : "offline"}',
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.end,
                softWrap: true,
                maxLines: 2,
              ),
            ),
            const SizedBox(width: 6),
            Semantics(
              label: 'Demo endpoint',
              child: Switch(
                key: const Key('demoSwitch'),
                value: online,
                onChanged: _toggle,
                thumbIcon: WidgetStatePropertyAll(
                  Icon(
                    online
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: _body(context),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_error) {
      return FilledButton(
        onPressed: _load,
        child: const Text('Could not load visits · Retry'),
      );
    }
    final visits = _visits;
    if (visits == null) return const CircularProgressIndicator();
    final synced = visits.where((v) => v.status == SyncStatus.synced).length;
    final issue = widget.sync.issue;
    final canRetry =
        issue != null ||
        _earlier > 0 ||
        visits.any((v) => v.status == SyncStatus.failed);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 116),
      itemCount: visits.isEmpty ? 2 : visits.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VisitSummary(day: _day, total: visits.length, synced: synced),
              if (issue != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    issue == SyncIssue.storage
                        ? 'Storage unavailable. Sync will retry in 5 seconds.'
                        : 'Sync stopped unexpectedly. Retry to resume.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (_earlier > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('Waiting from earlier days: $_earlier'),
                ),
              if (visits.isNotEmpty || canRetry)
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 6),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Visit log',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (canRetry)
                        TextButton.icon(
                          onPressed: widget.sync.inFlight.isEmpty
                              ? () => widget.sync.sync(force: true)
                              : null,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry all'),
                        ),
                    ],
                  ),
                ),
            ],
          );
        }
        if (visits.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 54),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  foregroundColor: Theme.of(context)
                      .colorScheme
                      .onSecondaryContainer,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .secondaryContainer,
                  child: const Icon(Icons.add_business_outlined, size: 40),
                ),
                const SizedBox(height: 20),
                Text(
                  'No visits yet',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tap Log visit to add your first shop.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }
        final visit = visits[i - 1];
        return VisitCard(
          key: ValueKey(visit.id),
          visit: visit,
          syncing: widget.sync.inFlight.contains(visit.id),
        );
      },
    );
  }
}
