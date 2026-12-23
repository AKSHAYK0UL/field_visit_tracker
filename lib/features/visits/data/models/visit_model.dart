import '../../domain/entities/visit.dart';

class VisitModel {
  const VisitModel({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.createdAt,
    required this.syncStatus,
    this.note,
    this.photoPath,
    this.syncedAt,
  });

  factory VisitModel.fromEntity(Visit visit) => VisitModel(
        id: visit.id,
        shopName: visit.shopName,
        outcome: visit.outcome,
        note: visit.note,
        photoPath: visit.photoPath,
        createdAt: visit.createdAt,
        syncStatus: visit.syncStatus,
        syncedAt: visit.syncedAt,
      );

  factory VisitModel.fromMap(Map<String, Object?> map) {
    return VisitModel(
      id: map['id']! as String,
      shopName: map['shop_name']! as String,
      outcome: VisitOutcome.values.firstWhere(
        (value) => value.name == map['outcome'] || value.label == map['outcome'],
        orElse: () =>
            throw FormatException('Unknown visit outcome: ${map["outcome"]}'),
      ),
      note: map['note'] as String?,
      photoPath: map['photo_path'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
      syncStatus: SyncStatus.values.firstWhere(
        (value) =>
            value.name == map['sync_status'] ||
            value.label == map['sync_status'],
        orElse: () => throw FormatException(
            'Unknown synchronization status: ${map["sync_status"]}'),
      ),
      syncedAt: map['synced_at'] == null
          ? null
          : DateTime.parse(map['synced_at']! as String),
    );
  }

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String? note;
  final String? photoPath;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final DateTime? syncedAt;

  Visit toEntity() => Visit(
        id: id,
        shopName: shopName,
        outcome: outcome,
        note: note,
        photoPath: photoPath,
        createdAt: createdAt,
        syncStatus: syncStatus,
        syncedAt: syncedAt,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'shop_name': shopName,
        'outcome': outcome.name,
        'note': note,
        'photo_path': photoPath,
        'created_at': createdAt.toIso8601String(),
        'sync_status': syncStatus.name,
        'synced_at': syncedAt?.toIso8601String(),
      };
}
