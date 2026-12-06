import '../core/uuid.dart';

// Category of a timeline medical record.
enum RecordCategory {
  visit,
  lab,
  imaging,
  prescription,
  note,
  vaccine,
  surgery;

  String get label => switch (this) {
        RecordCategory.visit => 'Doctor Visit',
        RecordCategory.lab => 'Lab Test',
        RecordCategory.imaging => 'Imaging',
        RecordCategory.prescription => 'Prescription',
        RecordCategory.note => 'Note',
        RecordCategory.vaccine => 'Vaccination',
        RecordCategory.surgery => 'Surgery',
      };

  static RecordCategory fromName(String? name) {
    for (final v in RecordCategory.values) {
      if (v.name == name) return v;
    }
    return RecordCategory.note;
  }
}

// A single entry on the patient's medical timeline.
class MedicalRecord {
  final String id;
  final String title;
  final DateTime date;
  final RecordCategory category;
  final String description;
  final String doctor;
  final List<String> tags;
  final List<String> attachmentIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  MedicalRecord({
    String? id,
    this.title = '',
    DateTime? date,
    this.category = RecordCategory.note,
    this.description = '',
    this.doctor = '',
    this.tags = const [],
    this.attachmentIds = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        date = date ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  MedicalRecord copyWith({
    String? title,
    DateTime? date,
    RecordCategory? category,
    String? description,
    String? doctor,
    List<String>? tags,
    List<String>? attachmentIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MedicalRecord(
      id: id,
      title: title ?? this.title,
      date: date ?? this.date,
      category: category ?? this.category,
      description: description ?? this.description,
      doctor: doctor ?? this.doctor,
      tags: tags ?? this.tags,
      attachmentIds: attachmentIds ?? this.attachmentIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'category': category.name,
        'description': description,
        'doctor': doctor,
        'tags': tags,
        'attachmentIds': attachmentIds,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory MedicalRecord.fromJson(Map<String, dynamic> json) {
    return MedicalRecord(
      id: (json['id'] as String?) ?? newId(),
      title: (json['title'] as String?) ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      category: RecordCategory.fromName(json['category'] as String?),
      description: (json['description'] as String?) ?? '',
      doctor: (json['doctor'] as String?) ?? '',
      tags: (json['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      attachmentIds: (json['attachmentIds'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
