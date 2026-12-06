import '../services/drive_service.dart';

/// Generic CRUD over a single Drive JSON-array collection file.
/// Records are matched by their stable `id` field for updates.
abstract class CollectionRepository<T> {
  CollectionRepository(
    this.drive,
    this.folder,
    this.fileName,
    this.fromJson,
    this.toJson,
  );

  final DriveService drive;
  final String folder;
  final String fileName;
  final T Function(Map<String, dynamic> json) fromJson;
  final Map<String, dynamic> Function(T value) toJson;

  Future<List<T>> list() async {
    final raw = await drive.readJsonList(folder, fileName);
    return raw.map(fromJson).toList();
  }

  Future<void> save(T item) =>
      drive.upsertJsonItem(folder, fileName, toJson(item));

  Future<void> delete(String id) =>
      drive.removeJsonItem(folder, fileName, id);
}
