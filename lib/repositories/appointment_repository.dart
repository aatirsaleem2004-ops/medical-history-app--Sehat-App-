import '../models/appointment.dart';
import '../services/drive_service.dart';
import 'collection_repository.dart';

class AppointmentRepository extends CollectionRepository<Appointment> {
  AppointmentRepository(DriveService drive)
      : super(
          drive,
          'Appointments',
          'appointments.json',
          Appointment.fromJson,
          (a) => a.toJson(),
        );

  /// Upcoming appointments, soonest first.
  Future<List<Appointment>> listUpcoming() async {
    final now = DateTime.now();
    final items = await list();
    final upcoming = items
        .where((a) =>
            a.status == AppointmentStatus.upcoming && !a.dateTime.isBefore(now))
        .toList();
    upcoming.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return upcoming;
  }

  /// All appointments, newest first.
  Future<List<Appointment>> listNewestFirst() async {
    final items = await list();
    items.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return items;
  }
}
