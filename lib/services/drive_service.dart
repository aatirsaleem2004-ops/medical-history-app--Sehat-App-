import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_error.dart';
import 'google_auth_service.dart';

/// Persistence layer on top of the official Google Drive API.
///
/// Storage layout (created automatically on first connect):
/// ```
/// MedicalHistoryApp/
///   PatientProfiles/profile.json
///   MedicalRecords/records.json
///   Medications/medications.json
///   LabReports/reports.json
///   BloodDonations/donations.json
///   Appointments/appointments.json
///   Vitals/vitals.json
///   Attachments/attachments.json   <- metadata index
///   Attachments/<uploaded files>   <- real Drive files
/// ```
///
/// Each `*.json` collection file holds a JSON array of record objects keyed
/// by stable `id`s. Uploaded documents live as real Drive files whose ids
/// are referenced from the metadata index. Files are never made public.
///
/// Deletion policy: deleting a record removes its JSON entry; deleting a
/// document moves the Drive file to trash AND removes its metadata entry.
/// Trashed files can be restored from Google Drive's trash for 30 days.
class DriveService {
  DriveService(this._auth);

  final GoogleAuthService _auth;

  static const String rootFolderName = 'MedicalHistoryApp';

  static const List<String> subfolders = [
    'PatientProfiles',
    'MedicalRecords',
    'Medications',
    'LabReports',
    'BloodDonations',
    'Appointments',
    'Vitals',
    'Attachments',
  ];

  static const String _prefsRootKey = 'drive.folder.root';
  static String _prefsSubKey(String name) => 'drive.folder.$name';

  final Map<String, String> _folderIds = {};

  /// Creates the root folder and subfolders if missing; caches ids.
  Future<void> ensureAppFolders() async {
    final prefs = await SharedPreferences.getInstance();
    final rootId = await _ensureFolder(
      rootFolderName,
      parentId: null,
      cached: prefs.getString(_prefsRootKey),
    );
    _folderIds[rootFolderName] = rootId;
    await prefs.setString(_prefsRootKey, rootId);

    for (final name in subfolders) {
      final id = await _ensureFolder(
        name,
        parentId: rootId,
        cached: prefs.getString(_prefsSubKey(name)),
      );
      _folderIds[name] = id;
      await prefs.setString(_prefsSubKey(name), id);
    }
  }

  /// Returns the cached folder id, resolving it first if needed.
  Future<String> folderId(String name) async {
    final cached = _folderIds[name];
    if (cached != null) return cached;
    await ensureAppFolders();
    final id = _folderIds[name];
    if (id == null) throw const DriveException('Folder unavailable.');
    return id;
  }

  /// Verifies access by listing the root folder. Returns the number of
  /// subfolders found; throws on auth/network failures.
  Future<int> verifyAccess() async {
    final rootId = await folderId(rootFolderName);
    final api = await _driveApi();
    final result = await _guard(() => api.files.list(
          q: "'$rootId' in parents and "
              "mimeType = 'application/vnd.google-apps.folder' and "
              'trashed = false',
          spaces: 'drive',
          $fields: 'files(id)',
          pageSize: 50,
        ));
    return result.files?.length ?? 0;
  }

  // ---------- JSON collections ----------

  /// Reads a JSON array collection file; missing file -> empty list.
  Future<List<Map<String, dynamic>>> readJsonList(
    String folder,
    String fileName,
  ) async {
    final fileId = await _findFileId(folder, fileName);
    if (fileId == null) return [];
    final bytes = await downloadBytes(fileId);
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  /// Reads a single JSON object file; missing file -> null.
  Future<Map<String, dynamic>?> readJsonObject(
    String folder,
    String fileName,
  ) async {
    final fileId = await _findFileId(folder, fileName);
    if (fileId == null) return null;
    final bytes = await downloadBytes(fileId);
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  }

  /// Creates or replaces [item] in the collection, matched by `item['id']`.
  Future<void> upsertJsonItem(
    String folder,
    String fileName,
    Map<String, dynamic> item,
  ) async {
    final id = item['id']?.toString();
    if (id == null || id.isEmpty) {
      throw const ValidationException('Record is missing an id.');
    }
    final items = await readJsonList(folder, fileName);
    final index = items.indexWhere((e) => e['id']?.toString() == id);
    if (index >= 0) {
      items[index] = item;
    } else {
      items.add(item);
    }
    await _writeJsonList(folder, fileName, items);
  }

  /// Removes the entry with [id] from the collection (no-op if absent).
  Future<void> removeJsonItem(
    String folder,
    String fileName,
    String id,
  ) async {
    final items = await readJsonList(folder, fileName);
    final kept = items.where((e) => e['id']?.toString() != id).toList();
    if (kept.length != items.length) {
      await _writeJsonList(folder, fileName, kept);
    }
  }

  /// Overwrites a single JSON object file (used for the patient profile).
  Future<void> writeJsonObject(
    String folder,
    String fileName,
    Map<String, dynamic> object,
  ) async {
    final bytes = utf8.encode(jsonEncode(object));
    await _writeFileBytes(folder, fileName, bytes, 'application/json');
  }

  // ---------- File (document) operations ----------

  /// Uploads raw bytes as a real Drive file under [folder].
  /// Returns the Drive file id.
  Future<String> uploadFile({
    required String folder,
    required String fileName,
    required List<int> bytes,
    required String mimeType,
  }) async {
    final api = await _driveApi();
    final parentId = await folderId(folder);
    final metadata = drive.File()
      ..name = fileName
      ..parents = [parentId]
      ..mimeType = mimeType;
    final media = drive.Media(
      Stream.value(bytes),
      bytes.length,
      contentType: mimeType,
    );
    final created = await _guard(
      () => api.files.create(metadata, uploadMedia: media),
    );
    final id = created.id;
    if (id == null || id.isEmpty) {
      throw const DriveException('Upload did not return a file id.');
    }
    return id;
  }

  Future<List<int>> downloadBytes(String fileId) async {
    final api = await _driveApi();
    final media = await _guard(
      () => api.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as Future<drive.Media>,
    );
    final bytes = <int>[];
    await for (final chunk in media.stream) {
      bytes.addAll(chunk);
    }
    return bytes;
  }

  Future<bool> fileExists(String fileId) async {
    try {
      final api = await _driveApi();
      final file = await _guard(
        () => api.files.get(fileId, $fields: 'id,trashed') as Future<drive.File>,
      );
      return file.trashed != true;
    } on NotFoundException {
      return false;
    }
  }

  /// Moves a Drive file to trash (recoverable for 30 days in Drive trash).
  Future<void> trashFile(String fileId) async {
    final api = await _driveApi();
    await _guard(() => api.files.update(drive.File()..trashed = true, fileId));
  }

  // ---------- internals ----------

  Future<drive.DriveApi> _driveApi() async {
    final client = await _auth.authClient();
    return drive.DriveApi(client);
  }

  Future<String> _ensureFolder(
    String name, {
    required String? parentId,
    required String? cached,
  }) async {
    final api = await _driveApi();
    if (cached != null && cached.isNotEmpty) {
      try {
        final existing = await _guard(
          () => api.files.get(cached, $fields: 'id,trashed') as Future<drive.File>,
        );
        if (existing.trashed != true) return cached;
      } on NotFoundException {
        // Cached id is stale; fall through and re-resolve by name.
      }
    }
    final query = StringBuffer("name = '$name' and ")
      ..write("mimeType = 'application/vnd.google-apps.folder' and ")
      ..write('trashed = false');
    if (parentId != null) {
      query.write(" and '$parentId' in parents");
    }
    final found = await _guard(() => api.files.list(
          q: query.toString(),
          spaces: 'drive',
          $fields: 'files(id)',
          pageSize: 5,
        ));
    final match = found.files?.firstOrNull;
    if (match?.id != null) return match!.id!;

    final created = await _guard(() => api.files.create(
          drive.File()
            ..name = name
            ..mimeType = 'application/vnd.google-apps.folder'
            ..parents = (parentId == null ? null : [parentId]),
          $fields: 'id',
        ));
    final id = created.id;
    if (id == null || id.isEmpty) {
      throw const DriveException('Could not create Drive folder.');
    }
    return id;
  }

  Future<String?> _findFileId(String folder, String fileName) async {
    final api = await _driveApi();
    final parentId = await folderId(folder);
    final safeName = fileName.replaceAll("'", r"\'");
    final found = await _guard(() => api.files.list(
          q: "name = '$safeName' and '$parentId' in parents and "
              'trashed = false',
          spaces: 'drive',
          $fields: 'files(id)',
          pageSize: 5,
        ));
    return found.files?.firstOrNull?.id;
  }

  Future<void> _writeJsonList(
    String folder,
    String fileName,
    List<Map<String, dynamic>> items,
  ) async {
    await _writeFileBytes(
      folder,
      fileName,
      utf8.encode(jsonEncode(items)),
      'application/json',
    );
  }

  Future<void> _writeFileBytes(
    String folder,
    String fileName,
    List<int> bytes,
    String mimeType,
  ) async {
    final api = await _driveApi();
    final existingId = await _findFileId(folder, fileName);
    final media = drive.Media(
      Stream.value(bytes),
      bytes.length,
      contentType: mimeType,
    );
    if (existingId == null) {
      final parentId = await folderId(folder);
      await _guard(() => api.files.create(
            drive.File()
              ..name = fileName
              ..parents = [parentId]
              ..mimeType = mimeType,
            uploadMedia: media,
          ));
    } else {
      await _guard(() => api.files.update(
            drive.File(),
            existingId,
            uploadMedia: media,
          ));
    }
  }

  /// Runs [op] once; retries once on transient network failures; maps
  /// Drive API errors to typed exceptions.
  Future<T> _guard<T>(Future<T> Function() op) async {
    try {
      return await op().timeout(const Duration(seconds: 60));
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status == 401 || e.status == 403) {
        throw const AuthExpiredException();
      }
      if (e.status == 404) {
        throw const NotFoundException('The requested item');
      }
      throw DriveException('Drive request failed (status ${e.status}).');
    } on TimeoutException {
      throw const NetworkException();
    } on SocketException {
      // One retry for transient connectivity blips.
      try {
        return await op().timeout(const Duration(seconds: 60));
      } on SocketException {
        throw const NetworkException();
      } on TimeoutException {
        throw const NetworkException();
      } on drive.DetailedApiRequestError catch (e) {
        if (e.status == 401 || e.status == 403) {
          throw const AuthExpiredException();
        }
        throw DriveException('Drive request failed (status ${e.status}).');
      }
    } on http.ClientException {
      throw const NetworkException();
    }
  }
}
