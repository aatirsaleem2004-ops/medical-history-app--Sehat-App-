import 'file_download_stub.dart'
    if (dart.library.html) 'file_download_web.dart' as impl;

/// Downloads [bytes] to the device and opens / saves them using the
/// platform-appropriate mechanism.
///
/// - Mobile/desktop: writes to the temp directory and opens with the
///   system viewer via open_filex.
/// - Web: triggers a browser download via a Blob URL.
Future<void> saveAndOpenFile({
  required String fileName,
  required List<int> bytes,
  required String mimeType,
}) =>
    impl.saveAndOpenFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
