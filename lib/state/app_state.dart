import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_error.dart';
import '../repositories/appointment_repository.dart';
import '../repositories/attachment_repository.dart';
import '../repositories/blood_donation_repository.dart';
import '../repositories/lab_report_repository.dart';
import '../repositories/medical_record_repository.dart';
import '../repositories/medication_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/vital_repository.dart';
import '../services/drive_service.dart';
import '../services/google_auth_service.dart';

enum ConnectionStatus { signedOut, signingIn, connecting, ready, error }

/// Root state: Google auth, Drive access, repositories, connection status.
/// Medical data lives ONLY in Google Drive (plus in-memory after load);
/// SharedPreferences holds only the folder-id cache and last account email.
class AppState extends ChangeNotifier {
  final GoogleAuthService auth = GoogleAuthService();
  late final DriveService drive = DriveService(auth);
  late final ProfileRepository profiles = ProfileRepository(drive);
  late final MedicalRecordRepository records =
      MedicalRecordRepository(drive);
  late final MedicationRepository medications = MedicationRepository(drive);
  late final LabReportRepository labReports = LabReportRepository(drive);
  late final AppointmentRepository appointments =
      AppointmentRepository(drive);
  late final VitalRepository vitals = VitalRepository(drive);
  late final BloodDonationRepository donations =
      BloodDonationRepository(drive);
  late final AttachmentRepository attachments =
      AttachmentRepository(drive);

  ConnectionStatus status = ConnectionStatus.signedOut;
  String? errorMessage;
  String? lastAccountEmail;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authEventsSub;

  static const _prefsEmailKey = 'auth.lastEmail';

  bool get isReady => status == ConnectionStatus.ready;
  bool get isBusy =>
      status == ConnectionStatus.signingIn ||
      status == ConnectionStatus.connecting;

  /// True where programmatic interactive sign-in works (mobile). On web
  /// the GIS button must be used instead (see web_button.dart).
  bool get supportsDirectSignIn => auth.supportsAuthenticate;

  /// Web only: the user signed in via the GIS button but the Drive scope
  /// still needs an interactive grant (must come from a button tap).
  bool get needsDriveAuthorization =>
      !supportsDirectSignIn &&
      auth.isSignedIn &&
      status == ConnectionStatus.signedOut;

  @override
  void dispose() {
    _authEventsSub?.cancel();
    super.dispose();
  }

  /// Restores a previous session silently at startup.
  Future<void> init() async {
    // Web: the GIS button completes authentication outside signIn();
    // listen for it here so the flow can finish.
    _authEventsSub ??=
        auth.authenticationEvents.listen(_handleAuthEvent, onError: (_) {
      if (status == ConnectionStatus.signingIn) {
        status = ConnectionStatus.signedOut;
        errorMessage = 'Sign-in did not complete. Please try again.';
        notifyListeners();
      }
    });
    final prefs = await SharedPreferences.getInstance();
    lastAccountEmail = prefs.getString(_prefsEmailKey);
    status = ConnectionStatus.signingIn;
    notifyListeners();
    try {
      final account = await auth.signInSilently();
      if (account == null) {
        status = ConnectionStatus.signedOut;
      } else {
        await _connectFolders();
        return;
      }
    } on AppException catch (e) {
      status = ConnectionStatus.signedOut;
      errorMessage = e.userMessage;
    } catch (_) {
      // Never leave the UI stuck on the spinner: surface unexpected
      // failures (e.g. Google Sign-In misconfiguration) as a readable error.
      status = ConnectionStatus.signedOut;
      errorMessage =
          'Google Sign-In could not start. Please complete the setup steps in docs/SETUP_GOOGLE_DRIVE.md and try again.';
    }
    notifyListeners();
  }

  /// Interactive sign-in. Returns true when Drive is reachable.
  ///
  /// Mobile only: on web [supportsDirectSignIn] is false and the GIS
  /// button drives authentication via [authenticationEvents] instead.
  Future<bool> signIn() async {
    if (!supportsDirectSignIn) return false;
    status = ConnectionStatus.signingIn;
    errorMessage = null;
    notifyListeners();
    try {
      final account = await auth.signIn();
      await _afterAuthorized(account);
      return true;
    } on AppException catch (e) {
      status = ConnectionStatus.error;
      errorMessage = e.userMessage;
      notifyListeners();
      return false;
    } catch (_) {
      status = ConnectionStatus.error;
      errorMessage =
          'Google Sign-In failed to start. Please complete the setup steps in docs/SETUP_GOOGLE_DRIVE.md and try again.';
      notifyListeners();
      return false;
    }
  }

  /// Web: called when the GIS button flow completes authentication.
  /// Tries silent Drive authorization; if the scope was never granted,
  /// leaves [needsDriveAuthorization] true so the UI can offer the
  /// interactive grant button.
  Future<void> _handleAuthEvent(GoogleSignInAuthenticationEvent event) async {
    if (event is! GoogleSignInAuthenticationEventSignIn) return;
    status = ConnectionStatus.signingIn;
    errorMessage = null;
    notifyListeners();
    try {
      final authorized = await auth.adoptWebAccount(event.user);
      if (authorized) {
        await _afterAuthorized(event.user);
      } else {
        // Signed in, but Drive scope needs an interactive grant.
        status = ConnectionStatus.signedOut;
        notifyListeners();
      }
    } on AppException catch (e) {
      status = ConnectionStatus.error;
      errorMessage = e.userMessage;
      notifyListeners();
    } catch (_) {
      status = ConnectionStatus.error;
      errorMessage = 'Google Sign-In failed. Please try again.';
      notifyListeners();
    }
  }

  /// Web: interactively requests the Drive scope. Must be called from a
  /// user gesture (button tap) — browsers block the popup otherwise.
  /// Returns true when Drive is reachable.
  Future<bool> authorizeDriveAccess() async {
    final account = auth.account;
    if (account == null) return false;
    status = ConnectionStatus.signingIn;
    errorMessage = null;
    notifyListeners();
    try {
      await auth.authorizeInteractive();
      await _afterAuthorized(account);
      return true;
    } on AppException catch (e) {
      status = ConnectionStatus.error;
      errorMessage = e.userMessage;
      notifyListeners();
      return false;
    } catch (_) {
      status = ConnectionStatus.error;
      errorMessage = 'Could not get Drive permission. Please try again.';
      notifyListeners();
      return false;
    }
  }

  /// Shared tail after the account is authorized: remember it, then
  /// ensure the Drive folder structure exists.
  Future<void> _afterAuthorized(GoogleSignInAccount account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsEmailKey, account.email);
    lastAccountEmail = account.email;
    await _connectFolders();
  }

  Future<void> _connectFolders() async {
    status = ConnectionStatus.connecting;
    notifyListeners();
    try {
      await drive.ensureAppFolders();
      status = ConnectionStatus.ready;
      errorMessage = null;
    } on AppException catch (e) {
      status = ConnectionStatus.error;
      errorMessage = e.userMessage;
    }
    notifyListeners();
  }

  /// Re-checks that the Drive folder is reachable. Returns subfolder count.
  Future<int> verifyAccess() => drive.verifyAccess();

  Future<void> retry() async {
    if (auth.isSignedIn) {
      await _connectFolders();
    } else {
      await signIn();
    }
  }

  Future<void> signOut() async {
    await auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith('drive.'))) {
      await prefs.remove(key);
    }
    status = ConnectionStatus.signedOut;
    errorMessage = null;
    notifyListeners();
  }

  /// Revokes the app's Google access entirely.
  Future<void> disconnect() async {
    await auth.disconnect();
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith('drive.'))) {
      await prefs.remove(key);
    }
    await prefs.remove(_prefsEmailKey);
    lastAccountEmail = null;
    status = ConnectionStatus.signedOut;
    errorMessage = null;
    notifyListeners();
  }
}
