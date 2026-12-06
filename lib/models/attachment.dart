import '../core/uuid.dart';

// A file attachment (e.g. Google Drive file) linked to a record.
class Attachment {
  final String id;
  final String driveFileId;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String ownerRecordId;
  final String ownerKind;
  final DateTime createdAt;
  final DateTime updatedAt;

  Attachment({
    String? id,
    required this.driveFileId,
    required this.fileName,
    required this.mimeType,
    this.sizeBytes = 0,
    DateTime? uploadedAt,
    required this.ownerRecordId,
    required this.ownerKind,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        uploadedAt = uploadedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Attachment copyWith({
    String? driveFileId,
    String? fileName,
    String? mimeType,
    int? sizeBytes,
    DateTime? uploadedAt,
    String? ownerRecordId,
    String? ownerKind,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Attachment(
      id: id,
      driveFileId: driveFileId ?? this.driveFileId,
      fileName: fileName ?? this.fileName,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      ownerRecordId: ownerRecordId ?? this.ownerRecordId,
      ownerKind: ownerKind ?? this.ownerKind,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'driveFileId': driveFileId,
        'fileName': fileName,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        'uploadedAt': uploadedAt.toIso8601String(),
        'ownerRecordId': ownerRecordId,
        'ownerKind': ownerKind,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Attachment.fromJson(Map<String, dynamic> json) {
    return Attachment(
      id: (json['id'] as String?) ?? newId(),
      driveFileId: (json['driveFileId'] as String?) ?? '',
      fileName: (json['fileName'] as String?) ?? '',
      mimeType: (json['mimeType'] as String?) ?? '',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      uploadedAt: DateTime.tryParse(json['uploadedAt'] as String? ?? '') ?? DateTime.now(),
      ownerRecordId: (json['ownerRecordId'] as String?) ?? '',
      ownerKind: (json['ownerKind'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
