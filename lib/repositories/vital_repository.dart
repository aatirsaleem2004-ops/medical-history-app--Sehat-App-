import '../models/vital.dart';
import '../services/drive_service.dart';
import 'collection_repository.dart';

class VitalRepository extends CollectionRepository<Vital> {
  VitalRepository(DriveService drive)
      : super(
          drive,
          'Vitals',
          'vitals.json',
          Vital.fromJson,
          (v) => v.toJson(),
        );

  /// The most recent reading per vital type.
  Future<Map<VitalType, Vital>> latestByType() async {
    final items = await list();
    final latest = <VitalType, Vital>{};
    for (final v in items) {
      final current = latest[v.type];
      if (current == null || v.measuredAt.isAfter(current.measuredAt)) {
        latest[v.type] = v;
      }
    }
    return latest;
  }
}
