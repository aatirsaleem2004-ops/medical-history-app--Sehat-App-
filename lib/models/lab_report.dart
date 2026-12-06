import '../core/uuid.dart';

// Category of a lab report.
enum LabCategory {
  blood,
  imaging,
  general;

  String get label => switch (this) {
        LabCategory.blood => 'Blood Work',
        LabCategory.imaging => 'Imaging',
        LabCategory.general => 'General',
      };

  static LabCategory fromName(String? name) {
    for (final v in LabCategory.values) {
      if (v.name == name) return v;
    }
    return LabCategory.general;
  }
}

// One measured value inside a lab report.
class LabMetric {
  final String label;
  final String value;
  final String unit;
  final String ref;
  final bool normal;

  const LabMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.ref,
    this.normal = true,
  });

  LabMetric copyWith({
    String? label,
    String? value,
    String? unit,
    String? ref,
    bool? normal,
  }) {
    return LabMetric(
      label: label ?? this.label,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      ref: ref ?? this.ref,
      normal: normal ?? this.normal,
    );
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        'value': value,
        'unit': unit,
        'ref': ref,
        'normal': normal,
      };

  factory LabMetric.fromJson(Map<String, dynamic> json) {
    return LabMetric(
      label: (json['label'] as String?) ?? '',
      value: (json['value'] as String?) ?? '',
      unit: (json['unit'] as String?) ?? '',
      ref: (json['ref'] as String?) ?? '',
      normal: (json['normal'] as bool?) ?? true,
    );
  }
}

// A lab or imaging report with its measured metrics.
class LabReport {
  final String id;
  final String title;
  final String lab;
  final DateTime date;
  final LabCategory category;
  final List<LabMetric> metrics;
  final String impression;
  final String radiologist;
  final List<String> attachmentIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  LabReport({
    String? id,
    this.title = '',
    this.lab = '',
    DateTime? date,
    this.category = LabCategory.general,
    this.metrics = const [],
    this.impression = '',
    this.radiologist = '',
    this.attachmentIds = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        date = date ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  LabReport copyWith({
    String? title,
    String? lab,
    DateTime? date,
    LabCategory? category,
    List<LabMetric>? metrics,
    String? impression,
    String? radiologist,
    List<String>? attachmentIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LabReport(
      id: id,
      title: title ?? this.title,
      lab: lab ?? this.lab,
      date: date ?? this.date,
      category: category ?? this.category,
      metrics: metrics ?? this.metrics,
      impression: impression ?? this.impression,
      radiologist: radiologist ?? this.radiologist,
      attachmentIds: attachmentIds ?? this.attachmentIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'lab': lab,
        'date': date.toIso8601String(),
        'category': category.name,
        'metrics': metrics.map((m) => m.toJson()).toList(),
        'impression': impression,
        'radiologist': radiologist,
        'attachmentIds': attachmentIds,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory LabReport.fromJson(Map<String, dynamic> json) {
    return LabReport(
      id: (json['id'] as String?) ?? newId(),
      title: (json['title'] as String?) ?? '',
      lab: (json['lab'] as String?) ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      category: LabCategory.fromName(json['category'] as String?),
      metrics: (json['metrics'] as List?)
              ?.whereType<Map>()
              .map((e) => LabMetric.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      impression: (json['impression'] as String?) ?? '',
      radiologist: (json['radiologist'] as String?) ?? '',
      attachmentIds: (json['attachmentIds'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
