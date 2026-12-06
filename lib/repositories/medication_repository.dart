import '../models/medication.dart';
import '../services/drive_service.dart';
import 'collection_repository.dart';

class MedicationRepository extends CollectionRepository<Medication> {
  MedicationRepository(DriveService drive)
      : super(
          drive,
          'Medications',
          'medications.json',
          Medication.fromJson,
          (m) => m.toJson(),
        );

  Future<List<Medication>> listByName() async {
    final items = await list();
    items.sort((a, b) => a.name.compareTo(b.name));
    return items;
  }
}
