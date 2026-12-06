import '../models/medical_record.dart';
import '../services/drive_service.dart';
import 'collection_repository.dart';

class MedicalRecordRepository extends CollectionRepository<MedicalRecord> {
  MedicalRecordRepository(DriveService drive)
      : super(
          drive,
          'MedicalRecords',
          'records.json',
          MedicalRecord.fromJson,
          (r) => r.toJson(),
        );

  /// Newest first.
  Future<List<MedicalRecord>> listNewestFirst() async {
    final items = await list();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }
}
