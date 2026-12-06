import '../models/attachment.dart';
import '../services/drive_service.dart';
import 'collection_repository.dart';

/// Metadata index for uploaded documents. The real files live in the
/// Drive `Attachments` folder; this repo tracks the id -> file mapping.
///
/// Deletion policy: [deleteWithFile] moves the Drive file to trash AND
/// removes the metadata entry, then the caller unlinks it from the record.
class AttachmentRepository extends CollectionRepository<Attachment> {
  AttachmentRepository(DriveService drive)
      : super(
          drive,
          'Attachments',
          'attachments.json',
          Attachment.fromJson,
          (a) => a.toJson(),
        );

  Future<List<Attachment>> forRecord(String ownerRecordId) async {
    final items = await list();
    final matches =
        items.where((a) => a.ownerRecordId == ownerRecordId).toList();
    matches.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    return matches;
  }

  Future<void> deleteWithFile(String id) async {
    final items = await list();
    final match = items.where((a) => a.id == id).toList();
    if (match.isEmpty) return;
    final attachment = match.first;
    if (attachment.driveFileId.isNotEmpty) {
      try {
        await drive.trashFile(attachment.driveFileId);
      } on Exception {
        // If the file is already gone (renamed/deleted in Drive),
        // still clean up the metadata entry.
      }
    }
    await delete(id);
  }
}
