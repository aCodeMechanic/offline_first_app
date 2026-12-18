import 'dart:math';

/// Durable sync states. "Syncing" is deliberately not persisted: if the app
/// dies mid-request the row stays [pending] and is simply sent again.
enum SyncStatus { pending, failed, synced }

const outcomes = [
  'Successful',
  'Follow-up needed',
  'Shop closed',
  'Not interested',
];

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.photoPath,
    this.status = SyncStatus.pending,
    this.attempts = 0,
    this.nextAttemptAt,
    this.lastError,
  });

  final String id;
  final String shopName;
  final String outcome;
  final String note;
  final DateTime createdAt;
  final String? photoPath;
  final SyncStatus status;
  final int attempts;
  final DateTime? nextAttemptAt;
  final String? lastError;

  Map<String, Object?> toMap() => {
    'id': id,
    'shop_name': shopName,
    'outcome': outcome,
    'note': note,
    'created_at': createdAt.toUtc().millisecondsSinceEpoch,
    'photo_path': photoPath,
    'status': status.name,
    'attempts': attempts,
    'next_attempt_at': nextAttemptAt?.toUtc().millisecondsSinceEpoch,
    'last_error': lastError,
  };

  factory Visit.fromMap(Map<String, Object?> m) {
    final next = m['next_attempt_at'] as int?;
    return Visit(
      id: m['id'] as String,
      shopName: m['shop_name'] as String,
      outcome: m['outcome'] as String,
      note: m['note'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      photoPath: m['photo_path'] as String?,
      status: SyncStatus.values.byName(m['status'] as String),
      attempts: m['attempts'] as int,
      nextAttemptAt: next == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(next),
      lastError: m['last_error'] as String?,
    );
  }

  Visit copyWith({
    String? photoPath,
    SyncStatus? status,
    int? attempts,
    DateTime? nextAttemptAt,
    String? lastError,
  }) => Visit(
    id: id,
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: createdAt,
    photoPath: photoPath ?? this.photoPath,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: status == SyncStatus.synced
        ? null
        : nextAttemptAt ?? this.nextAttemptAt,
    lastError: status == SyncStatus.synced ? null : lastError ?? this.lastError,
  );
}

final _random = Random.secure();

/// 128-bit random hex id, stable for the life of the visit. Reused on every
/// sync attempt so the server can upsert idempotently.
String newVisitId() => List.generate(
  16,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
