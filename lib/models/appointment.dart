import '../core/uuid.dart';

// Status of a scheduled appointment.
enum AppointmentStatus {
  upcoming,
  completed,
  cancelled;

  String get label => switch (this) {
        AppointmentStatus.upcoming => 'Upcoming',
        AppointmentStatus.completed => 'Completed',
        AppointmentStatus.cancelled => 'Cancelled',
      };

  static AppointmentStatus fromName(String? name) {
    for (final v in AppointmentStatus.values) {
      if (v.name == name) return v;
    }
    return AppointmentStatus.upcoming;
  }
}

// A scheduled doctor appointment.
class Appointment {
  final String id;
  final String doctor;
  final String type;
  final DateTime dateTime;
  final String location;
  final String notes;
  final AppointmentStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  Appointment({
    String? id,
    this.doctor = '',
    this.type = '',
    DateTime? dateTime,
    this.location = '',
    this.notes = '',
    this.status = AppointmentStatus.upcoming,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        dateTime = dateTime ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Appointment copyWith({
    String? doctor,
    String? type,
    DateTime? dateTime,
    String? location,
    String? notes,
    AppointmentStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Appointment(
      id: id,
      doctor: doctor ?? this.doctor,
      type: type ?? this.type,
      dateTime: dateTime ?? this.dateTime,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'doctor': doctor,
        'type': type,
        'dateTime': dateTime.toIso8601String(),
        'location': location,
        'notes': notes,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: (json['id'] as String?) ?? newId(),
      doctor: (json['doctor'] as String?) ?? '',
      type: (json['type'] as String?) ?? '',
      dateTime: DateTime.tryParse(json['dateTime'] as String? ?? '') ?? DateTime.now(),
      location: (json['location'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      status: AppointmentStatus.fromName(json['status'] as String?),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
