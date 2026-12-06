import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_error.dart';
import '../core/file_download.dart';
import '../core/uuid.dart';
import '../models/attachment.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'chips.dart';
import 'state_views.dart';

/// Max upload size: 15 MB.
const int kMaxUploadBytes = 15 * 1024 * 1024;

const List<String> kAllowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

IconData mimeIcon(String mimeType, String fileName) {
  final lower = '$mimeType $fileName'.toLowerCase();
  if (lower.contains('pdf')) return Icons.picture_as_pdf_outlined;
  if (lower.contains('image') ||
      lower.contains('jpg') ||
      lower.contains('jpeg') ||
      lower.contains('png')) {
    return Icons.image_outlined;
  }
  return Icons.description_outlined;
}

/// A validated file chosen by the user, ready to upload.
class PickedUpload {
  final String fileName;
  final List<int> bytes;
  final String mimeType;

  PickedUpload({
    required this.fileName,
    required this.bytes,
    required this.mimeType,
  });
}

/// Opens the file picker and validates the chosen PDF/image.
/// Returns null when the user cancels.
Future<PickedUpload?> pickUploadFile() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: kAllowedExtensions,
    withData: true,
  );
  final picked = result?.files.firstOrNull;
  if (picked == null) return null;
  final bytes = picked.bytes;
  if (bytes == null || bytes.isEmpty) {
    throw const ValidationException('Could not read the selected file.');
  }
  if (bytes.length > kMaxUploadBytes) {
    throw const ValidationException(
      'File is too large. Please choose a file under 15 MB.',
    );
  }
  return PickedUpload(
    fileName: picked.name,
    bytes: bytes,
    mimeType: _mimeFor(picked.name),
  );
}

/// Uploads [picked] to the Drive Attachments folder and saves metadata.
/// Returns the saved [Attachment].
Future<Attachment> uploadPickedFile({
  required AppState app,
  required PickedUpload picked,
  required String ownerRecordId,
  required String ownerKind,
}) async {
  final driveFileId = await app.drive.uploadFile(
    folder: 'Attachments',
    fileName: '${DateTime.now().millisecondsSinceEpoch}_${picked.fileName}',
    bytes: picked.bytes,
    mimeType: picked.mimeType,
  );
  final attachment = Attachment(
    id: newId(),
    driveFileId: driveFileId,
    fileName: picked.fileName,
    mimeType: picked.mimeType,
    sizeBytes: picked.bytes.length,
    uploadedAt: DateTime.now(),
    ownerRecordId: ownerRecordId,
    ownerKind: ownerKind,
  );
  await app.attachments.save(attachment);
  return attachment;
}

/// Picks a PDF/image, uploads it to Drive, and saves attachment metadata.
/// Returns the saved [Attachment], or null if the user cancelled.
Future<Attachment?> pickAndUploadAttachment({
  required AppState app,
  required String ownerRecordId,
  required String ownerKind,
}) async {
  final picked = await pickUploadFile();
  if (picked == null) return null;
  return uploadPickedFile(
    app: app,
    picked: picked,
    ownerRecordId: ownerRecordId,
    ownerKind: ownerKind,
  );
}

String _mimeFor(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.png')) return 'image/png';
  return 'image/jpeg';
}

/// List of document attachments with view/download and delete actions.
class AttachmentList extends StatelessWidget {
  final AppState app;
  final List<Attachment> attachments;
  final Future<void> Function(Attachment attachment) onDelete;

  const AttachmentList({
    super.key,
    required this.app,
    required this.attachments,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) {
      return Text(
        'No documents attached.',
        style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
      );
    }
    return Column(
      children: [
        for (final a in attachments)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.veryLightBlue,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: ListTile(
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              leading: IconTile(
                icon: mimeIcon(a.mimeType, a.fileName),
                bg: AppColors.softBlue,
                fg: AppColors.deepBlue,
                size: 36,
              ),
              title: Text(
                a.fileName,
                style: AppText.labelMd.copyWith(fontSize: 12.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${formatBytes(a.sizeBytes)} • '
                '${DateFormat('MMM d, yyyy').format(a.uploadedAt)}',
                style: AppText.bodySm.copyWith(fontSize: 11),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'View / download',
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.deepBlue,
                    ),
                    onPressed: () => _view(context, a),
                  ),
                  IconButton(
                    tooltip: 'Delete document',
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.blood,
                    ),
                    onPressed: () => _delete(context, a),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _view(BuildContext context, Attachment a) async {
    await runWithProgress(
      context,
      dialogTitle: 'Downloading ${a.fileName}…',
      successMessage: '${a.fileName} ready',
      action: () async {
        final exists = await app.drive.fileExists(a.driveFileId);
        if (!exists) {
          throw const NotFoundException('The document file');
        }
        final bytes = await app.drive.downloadBytes(a.driveFileId);
        await saveAndOpenFile(
          fileName: a.fileName,
          bytes: bytes,
          mimeType: a.mimeType,
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, Attachment a) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete document?',
      message: '“${a.fileName}” will be moved to trash in Google Drive and '
          'removed from this record. You can restore it from Drive trash '
          'within 30 days.',
    );
    if (!confirmed || !context.mounted) return;
    final ok = await runWithProgress(
      context,
      dialogTitle: 'Deleting document…',
      successMessage: 'Document deleted',
      action: () => onDelete(a),
    );
    if (ok) {
      // Parent refreshes its list via onDelete side effects.
    }
  }
}
