import 'dart:io';

import 'package:flutter/material.dart';

import 'visit.dart';

class VisitCard extends StatelessWidget {
  const VisitCard({super.key, required this.visit, required this.syncing});
  final Visit visit;
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, color, icon) = syncing
        ? ('Syncing', colors.primary, Icons.sync)
        : switch (visit.status) {
            SyncStatus.pending => ('Pending', colors.tertiary, Icons.schedule),
            SyncStatus.failed => (
              'Sync failed · Will retry',
              colors.error,
              Icons.cloud_off_outlined,
            ),
            SyncStatus.synced => (
              'Synced',
              colors.primary,
              Icons.cloud_done_outlined,
            ),
          };
    final time = TimeOfDay.fromDateTime(visit.createdAt).format(context);
    return Card.filled(
      color: theme.brightness == Brightness.dark
          ? colors.surfaceContainerHigh
          : colors.surfaceContainerLowest,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _thumbnail(context),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.shopName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${visit.outcome} · $time',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (visit.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(visit.note),
              ),
            const Divider(height: 26),
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            if (!syncing && visit.status == SyncStatus.failed)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  _failure(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _failure() {
    final reason = switch (visit.lastError) {
      'Timed out' => 'Request timed out',
      'Acknowledgement lost' => 'No confirmation received',
      'Endpoint unreachable (stub offline)' => 'Demo offline',
      _ => 'Endpoint unavailable',
    };
    final due = visit.nextAttemptAt?.toLocal().toString().substring(11, 19);
    return due == null ? reason : '$reason · Next retry at $due';
  }

  Widget _thumbnail(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final path = visit.photoPath;
    final placeholder = ColoredBox(
      color: colors.secondaryContainer,
      child: Icon(
        Icons.storefront_outlined,
        color: colors.onSecondaryContainer,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox.square(
        dimension: 58,
        child: path == null
            ? placeholder
            : InkWell(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => Dialog(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          title: Text(visit.shopName),
                          trailing: CloseButton(
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        Flexible(
                          child: InteractiveViewer(
                            child: Image.file(
                              File(path),
                              errorBuilder: (_, _, _) =>
                                  const Text('Photo unavailable'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                child: Image.file(
                  File(path),
                  semanticLabel: 'View photo of ${visit.shopName}',
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                  errorBuilder: (_, _, _) => placeholder,
                ),
              ),
      ),
    );
  }
}
