import '../core/uuid.dart';

// A prescribed medicine with its dosing schedule and adherence log.
class Medication {
  final String id;
  final String name;
  final String strength;
  final String instruction;
  final String category;
  final String prescriber;
  final String schedule;
  final String pharmacy;
  final String pharmacyPhone;
  final List<String> takenDates;
  final String refillInfo;
  final DateTime createdAt;
  final DateTime updatedAt;

  Medication({
    String? id,
    this.name = '',
    this.strength = '',
    this.instruction = '',
    this.category = '',
    this.prescriber = '',
    this.schedule = '',
    this.pharmacy = '',
    this.pharmacyPhone = '',
    List<String>? takenDates,
    this.refillInfo = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        takenDates = takenDates ?? const [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool takenOn(String ymd) => takenDates.contains(ymd);

  Medication copyWith({
    String? name,
    String? strength,
    String? instruction,
    String? category,
    String? prescriber,
    String? schedule,
    String? pharmacy,
    String? pharmacyPhone,
    List<String>? takenDates,
    String? refillInfo,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Medication(
      id: id,
      name: name ?? this.name,
      strength: strength ?? this.strength,
      instruction: instruction ?? this.instruction,
      category: category ?? this.category,
      prescriber: prescriber ?? this.prescriber,
      schedule: schedule ?? this.schedule,
      pharmacy: pharmacy ?? this.pharmacy,
      pharmacyPhone: pharmacyPhone ?? this.pharmacyPhone,
      takenDates: takenDates ?? this.takenDates,
      refillInfo: refillInfo ?? this.refillInfo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'strength': strength,
        'instruction': instruction,
        'category': category,
        'prescriber': prescriber,
        'schedule': schedule,
        'pharmacy': pharmacy,
        'pharmacyPhone': pharmacyPhone,
        'takenDates': takenDates,
        'refillInfo': refillInfo,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: (json['id'] as String?) ?? newId(),
      name: (json['name'] as String?) ?? '',
      strength: (json['strength'] as String?) ?? '',
      instruction: (json['instruction'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      prescriber: (json['prescriber'] as String?) ?? '',
      schedule: (json['schedule'] as String?) ?? '',
      pharmacy: (json['pharmacy'] as String?) ?? '',
      pharmacyPhone: (json['pharmacyPhone'] as String?) ?? '',
      takenDates: (json['takenDates'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      refillInfo: (json['refillInfo'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
