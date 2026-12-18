import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'visit_photos.dart';

import 'sync_service.dart';
import 'visit.dart';
import 'visit_repository.dart';

/// Screen 2: log a visit. Saves locally first; sync happens afterwards.
class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({
    super.key,
    required this.repo,
    required this.sync,
    this.initialPhoto,
  });
  final String? initialPhoto;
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
  late String? _photoPath = widget.initialPhoto;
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
      if (mounted) setState(() => _photoPath = picked.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not add photo. Check permissions and try again.',
          ),
        ),
      );
    }
  }

  bool get _dirty =>
      _shop.text.isNotEmpty ||
      _note.text.isNotEmpty ||
      _outcome != null ||
      _photoPath != null;

  Future<void> _confirmDiscard(bool didPop, Object? result) async {
    if (didPop || _saving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this visit?'),
        content: const Text('Your changes have not been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final visit = Visit(
        id: _id,
        shopName: _shop.text.trim(),
        outcome: _outcome!,
        note: _note.text.trim(),
        createdAt: DateTime.now(),
        photoPath: _photoPath,
      );
      await saveWithPhoto(
        widget.repo,
        visit,
      ); // committed before we report success
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is FileSystemException
                ? 'Could not save photo. Remove or reselect it and try again.'
                : 'Could not save. Check device storage and try again.',
          ),
        ),
      );
      return; // form input is kept
    }
    widget.sync.changed();
    widget.sync.sync();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Log visit')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            key: const Key('saveButton'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(_saving ? 'Saving…' : 'Save visit'),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              canPop: !_saving && !_dirty,
              onPopInvokedWithResult: _confirmDiscard,
              onChanged: () => setState(() {}),
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(20),
                children: [
                  if (widget.initialPhoto != null &&
                      _photoPath == widget.initialPhoto)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Photo recovered. Enter the visit details to save it.',
                      ),
                    ),
                  TextFormField(
                    enabled: !_saving,
                    key: const Key('shopField'),
                    controller: _shop,
                    decoration: const InputDecoration(
                      labelText: 'Shop name *',
                      hintText: 'Enter the shop name',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Shop name is required'
                        : null,
                  ),
                  const SizedBox(height: 24),
                  Text('Visit outcome *', style: theme.textTheme.titleMedium),
                  FormField<String>(
                    key: const Key('outcomeField'),
                    validator: (v) => v == null ? 'Choose an outcome' : null,
                    builder: (field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final o in outcomes)
                              ChoiceChip(
                                label: Text(o),
                                avatar: _outcome == o
                                    ? null
                                    : Icon(
                                        [
                                          Icons.check_circle_outline,
                                          Icons.event_repeat,
                                          Icons.store_mall_directory_outlined,
                                          Icons.do_not_disturb_alt_outlined,
                                        ][outcomes.indexOf(o)],
                                        size: 18,
                                      ),
                                selected: field.value == o,
                                onSelected: _saving
                                    ? null
                                    : (_) {
                                        _outcome = o;
                                        field.didChange(o);
                                      },
                              ),
                          ],
                        ),
                        if (field.hasError)
                          Text(
                            field.errorText!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    enabled: !_saving,
                    controller: _note,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'Add details or next steps',
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const Divider(height: 40),
                  Text(
                    'Shop photo (optional)',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      if (_photoPath != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_photoPath!),
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      if (_photoPath != null)
                        IconButton(
                          tooltip: 'Remove photo',
                          onPressed: _saving
                              ? null
                              : () => setState(() => _photoPath = null),
                          icon: const Icon(Icons.close),
                        ),
                      FilledButton.tonalIcon(
                        onPressed: _saving
                            ? null
                            : () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(_photoPath == null ? 'Camera' : 'Retake'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Icon(
                        Icons.offline_pin_outlined,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('Saved on this device, even offline.'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
