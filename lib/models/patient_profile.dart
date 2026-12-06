import '../core/uuid.dart';

// Basic patient identity and emergency information.
class PatientProfile {
  final String id;
  final String name;
  final DateTime? dateOfBirth;
  final String bloodGroup;
  final List<String> allergies;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String doctorName;
  final String doctorPhone;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  PatientProfile({
    String? id,
    this.name = '',
    this.dateOfBirth,
    this.bloodGroup = '',
    this.allergies = const [],
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.doctorName = '',
    this.doctorPhone = '',
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  PatientProfile copyWith({
    String? name,
    DateTime? dateOfBirth,
    String? bloodGroup,
    List<String>? allergies,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? doctorName,
    String? doctorPhone,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PatientProfile(
      id: id,
      name: name ?? this.name,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
      doctorName: doctorName ?? this.doctorName,
      doctorPhone: doctorPhone ?? this.doctorPhone,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dateOfBirth': dateOfBirth?.toIso8601String(),
        'bloodGroup': bloodGroup,
        'allergies': allergies,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'doctorName': doctorName,
        'doctorPhone': doctorPhone,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    return PatientProfile(
      id: (json['id'] as String?) ?? newId(),
      name: (json['name'] as String?) ?? '',
      dateOfBirth: DateTime.tryParse(json['dateOfBirth'] as String? ?? ''),
      bloodGroup: (json['bloodGroup'] as String?) ?? '',
      allergies: (json['allergies'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      emergencyContactName: (json['emergencyContactName'] as String?) ?? '',
      emergencyContactPhone: (json['emergencyContactPhone'] as String?) ?? '',
      doctorName: (json['doctorName'] as String?) ?? '',
      doctorPhone: (json['doctorPhone'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
