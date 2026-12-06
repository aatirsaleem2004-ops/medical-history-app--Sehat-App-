import '../core/uuid.dart';

// Kind of a recorded vital sign.
enum VitalType {
  heartRate,
  bloodPressure,
  glucose,
  spo2,
  weight,
  temperature;

  String get label => switch (this) {
        VitalType.heartRate => 'Heart Rate',
        VitalType.bloodPressure => 'Blood Pressure',
        VitalType.glucose => 'Glucose',
        VitalType.spo2 => 'SpO2',
        VitalType.weight => 'Weight',
        VitalType.temperature => 'Temperature',
      };

  String get defaultUnit => switch (this) {
        VitalType.heartRate => 'bpm',
        VitalType.bloodPressure => 'mmHg',
        VitalType.glucose => 'mg/dL',
        VitalType.spo2 => '%',
        VitalType.weight => 'kg',
        VitalType.temperature => '°C',
      };

  static VitalType fromName(String? name) {
    for (final v in VitalType.values) {
      if (v.name == name) return v;
    }
    return VitalType.heartRate;
  }
}

// A single vital-sign reading.
class Vital {
  final String id;
  final VitalType type;
  final String value;
  final String unit;
  final String status;
  final DateTime measuredAt;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;

  Vital({
    String? id,
    this.type = VitalType.heartRate,
    this.value = '',
    this.unit = '',
    this.status = '',
    DateTime? measuredAt,
    this.note = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        measuredAt = measuredAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Vital copyWith({
    VitalType? type,
    String? value,
    String? unit,
    String? status,
    DateTime? measuredAt,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Vital(
      id: id,
      type: type ?? this.type,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      status: status ?? this.status,
      measuredAt: measuredAt ?? this.measuredAt,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'value': value,
        'unit': unit,
        'status': status,
        'measuredAt': measuredAt.toIso8601String(),
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Vital.fromJson(Map<String, dynamic> json) {
    return Vital(
      id: (json['id'] as String?) ?? newId(),
      type: VitalType.fromName(json['type'] as String?),
      value: (json['value'] as String?) ?? '',
      unit: (json['unit'] as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      measuredAt: DateTime.tryParse(json['measuredAt'] as String? ?? '') ?? DateTime.now(),
      note: (json['note'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
