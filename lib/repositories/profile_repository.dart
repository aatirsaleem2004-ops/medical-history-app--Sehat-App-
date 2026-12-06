import '../models/patient_profile.dart';
import '../services/drive_service.dart';

/// The patient profile is a single JSON object: PatientProfiles/profile.json.
class ProfileRepository {
  ProfileRepository(this._drive);

  final DriveService _drive;

  static const _folder = 'PatientProfiles';
  static const _fileName = 'profile.json';

  Future<PatientProfile?> load() async {
    final raw = await _drive.readJsonObject(_folder, _fileName);
    if (raw == null) return null;
    return PatientProfile.fromJson(raw);
  }

  Future<void> save(PatientProfile profile) => _drive.writeJsonObject(
        _folder,
        _fileName,
        profile.copyWith(updatedAt: DateTime.now()).toJson(),
      );
}
