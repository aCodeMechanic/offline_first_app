import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'sync_api.dart';
import 'sync_service.dart';
import 'visit.dart';
import 'visit_repository.dart';

/// Screen 1: today's visits (device-local calendar day), newest first.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.repo,
    required this.api,
    required this.sync,
  });

  final VisitRepository repo;
  final FakeSyncApi api;
  final SyncService sync;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  List<Visit> _visits = [];
  int _unsyncedTotal = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    widget.sync.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.sync.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);
    final visits = await widget.repo.visitsBetween(start, end);
    final unsynced = await widget.repo.unsynced();
    if (!mounted) return;
    setState(() {
      _visits = visits;
      _unsyncedTotal = unsynced.length;
      _loaded = true;
    });
  }

  Future<void> _openForm() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogVisitScreen(repo: widget.repo, sync: widget.sync),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Visit saved on this device')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = widget.api.online;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's visits"),
        actions: [
          Row(
            children: [
              Text(online ? 'Stub online' : 'Stub offline'),
              Switch(
                key: const Key('stubSwitch'),
                value: online,
                onChanged: (v) {
                  setState(() => widget.api.online = v);
                  if (v) widget.sync.sync(force: true);
                },
              ),
            ],
          ),
          IconButton(
            tooltip: 'Retry sync now',
            icon: const Icon(Icons.sync),
            onPressed: () => widget.sync.sync(force: true),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_unsyncedTotal > 0)
                  MaterialBanner(
                    content: Text(
                      '$_unsyncedTotal visit(s) waiting to sync '
                      '(includes earlier days)',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => widget.sync.sync(force: true),
                        child: const Text('Retry now'),
                      ),
                    ],
                  ),
                Expanded(
                  child: _visits.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No visits logged today.\nTap "Log visit" to add one.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _visits.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, i) => _VisitTile(
                            visit: _visits[i],
                            syncing: widget.sync.inFlight.contains(
                              _visits[i].id,
                            ),
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
    );
  }
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({required this.visit, required this.syncing});
  final Visit visit;
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    final t = TimeOfDay.fromDateTime(visit.createdAt).format(context);
    final subtitle = [
      '${visit.outcome} · $t',
      if (visit.note.isNotEmpty) visit.note,
      if (visit.status == SyncStatus.failed)
        'Last error: ${visit.lastError} (attempt ${visit.attempts})',
    ].join('\n');
    return ListTile(
      leading: visit.photoPath != null && File(visit.photoPath!).existsSync()
          ? ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.file(
                File(visit.photoPath!),
                width: 48,
                height: 48,
                fit: BoxFit.cover,
              ),
            )
          : const Icon(Icons.storefront, size: 40),
      title: Text(visit.shopName),
      subtitle: Text(subtitle),
      isThreeLine: subtitle.contains('\n'),
      trailing: _StatusChip(status: visit.status, syncing: syncing),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.syncing});
  final SyncStatus status;
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = syncing
        ? ('Syncing', Colors.blue, Icons.sync)
        : switch (status) {
            SyncStatus.pending => ('Pending', Colors.orange, Icons.schedule),
            SyncStatus.failed => (
              'Failed – will retry',
              Colors.red,
              Icons.error_outline,
            ),
            SyncStatus.synced => ('Synced', Colors.green, Icons.check_circle),
          };
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label, style: TextStyle(color: color, fontSize: 12)),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// Screen 2: log a visit. Saves locally first; sync happens afterwards.
class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key, required this.repo, required this.sync});
  final VisitRepository repo;
  final SyncService sync;

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  final _id = newVisitId();
  String? _outcome;
  String? _photoPath;
  bool _saving = false;

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 70,
      );
      if (picked == null) return;
      // Copy out of the picker's temp/cache dir so the photo survives restarts.
      final dir = Directory(
        p.join((await getApplicationDocumentsDirectory()).path, 'photos'),
      );
      await dir.create(recursive: true);
      final dest = p.join(dir.path, '$_id${p.extension(picked.path)}');
      await File(picked.path).copy(dest);
      if (mounted) setState(() => _photoPath = dest);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not add photo: $e')));
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final visit = Visit(
      id: _id,
      shopName: _shop.text.trim(),
      outcome: _outcome!,
      note: _note.text.trim(),
      createdAt: DateTime.now(),
      photoPath: _photoPath,
    );
    try {
      await widget.repo.insert(visit); // committed before we report success
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save visit, please try again. ($e)')),
      );
      return; // form input is kept
    }
    widget.sync.changed();
    widget.sync.sync();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log visit')),
      body: Form(
        key: _formKey,
        // Clears an error as soon as the field is corrected.
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('shopField'),
              controller: _shop,
              decoration: const InputDecoration(
                labelText: 'Shop name *',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Shop name is required'
                  : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('outcomeField'),
              initialValue: _outcome,
              decoration: const InputDecoration(
                labelText: 'Outcome *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final o in outcomes)
                  DropdownMenuItem(value: o, child: Text(o)),
              ],
              onChanged: (v) => setState(() => _outcome = v),
              validator: (v) => v == null ? 'Choose an outcome' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_photoPath != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Image.file(
                      File(_photoPath!),
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _saving
                      ? null
                      : () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: Text(_photoPath == null ? 'Shop photo' : 'Retake'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => _pickPhoto(ImageSource.gallery),
                  child: const Text('From gallery'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('saveButton'),
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save visit'),
            ),
          ],
        ),
      ),
    );
  }
}
