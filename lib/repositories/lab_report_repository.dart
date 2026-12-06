import '../models/lab_report.dart';
import '../services/drive_service.dart';
import 'collection_repository.dart';

class LabReportRepository extends CollectionRepository<LabReport> {
  LabReportRepository(DriveService drive)
      : super(
          drive,
          'LabReports',
          'reports.json',
          LabReport.fromJson,
          (r) => r.toJson(),
        );

  /// Newest first.
  Future<List<LabReport>> listNewestFirst() async {
    final items = await list();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  /// Blood-test records (drives the Blood tab).
  Future<List<LabReport>> listBloodWork() async {
    final items = await listNewestFirst();
    return items.where((r) => r.category == LabCategory.blood).toList();
  }
}
