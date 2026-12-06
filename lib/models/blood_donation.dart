import '../core/uuid.dart';

// A logged blood donation.
class BloodDonation {
  final String id;
  final DateTime date;
  final String location;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  BloodDonation({
    String? id,
    DateTime? date,
    this.location = '',
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        date = date ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  BloodDonation copyWith({
    DateTime? date,
    String? location,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BloodDonation(
      id: id,
      date: date ?? this.date,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'location': location,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BloodDonation.fromJson(Map<String, dynamic> json) {
    return BloodDonation(
      id: (json['id'] as String?) ?? newId(),
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      location: (json['location'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
