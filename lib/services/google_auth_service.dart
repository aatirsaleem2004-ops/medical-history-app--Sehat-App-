import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

import '../core/app_error.dart';

/// Wraps google_sign_in v7 for Google Drive authorization.
///
/// Requests only [drive.DriveApi.driveFileScope]: the app can see and manage
/// only the files it created. No credentials, tokens, or secrets are stored
/// in code — tokens are held by the google_sign_in plugin and are never
/// logged.
class GoogleAuthService {
  static const List<String> driveScopes = [drive.DriveApi.driveFileScope];

  final GoogleSignIn _signIn = GoogleSignIn.instance;
  GoogleSignInAccount? _account;
  bool _initialized = false;

  bool get isSignedIn => _account != null;
  GoogleSignInAccount? get account => _account;
  String? get email => _account?.email;
  String? get displayName => _account?.displayName;
  String? get photoUrl => _account?.photoUrl;

  /// Whether the platform supports programmatic interactive sign-in.
  /// False on web: there the GIS button (see web_button.dart) must be used.
  bool get supportsAuthenticate => _signIn.supportsAuthenticate();

  /// Sign-in/sign-out events. Drives the web button flow: the GIS button
  /// completes authentication outside of [signIn], and this stream reports it.
  Stream<GoogleSignInAuthenticationEvent> get authenticationEvents =>
      _signIn.authenticationEvents;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _signIn.initialize();
    _initialized = true;
  }

  /// Restores a previous session without UI. Returns the account or null.
  Future<GoogleSignInAccount?> signInSilently() async {
    await _ensureInitialized();
    try {
      final future = _signIn.attemptLightweightAuthentication();
      _account = future == null ? null : await future;
    } on GoogleSignInException {
      _account = null;
    }
    return _account;
  }

  /// Interactive sign-in. Throws [AuthRequiredException] when the user
  /// cancels, and [NetworkException] on transport failures.
  ///
  /// Only supported where [supportsAuthenticate] is true (not on web —
  /// web uses the GIS button and [authenticationEvents] instead).
  Future<GoogleSignInAccount> signIn() async {
    await _ensureInitialized();
    try {
      _account = await _signIn.authenticate(scopeHint: driveScopes);
    } on GoogleSignInException catch (e) {
      _account = null;
      throw _mapSignInException(e);
    }
    // Ensure the Drive scope is actually authorized (may need a prompt).
    final headers = await _account!.authorizationClient.authorizationHeaders(
      driveScopes,
      promptIfNecessary: true,
    );
    if (headers == null) {
      _account = null;
      throw const AuthRequiredException('Drive permission not granted.');
    }
    return _account!;
  }

  /// Registers an account authenticated via the web GIS button, then tries
  /// to obtain Drive authorization silently (no UI). Returns true when
  /// Drive headers are available; false means the user must still grant
  /// the Drive scope interactively via [authorizeInteractive].
  Future<bool> adoptWebAccount(GoogleSignInAccount webAccount) async {
    await _ensureInitialized();
    _account = webAccount;
    final headers =
        await webAccount.authorizationClient.authorizationHeaders(driveScopes);
    return headers != null;
  }

  /// Interactively requests the Drive scope. On web this may open a popup,
  /// so it must be called from a user gesture (e.g. a button's onPressed).
  Future<void> authorizeInteractive() async {
    final account = _account;
    if (account == null) throw const AuthRequiredException();
    try {
      await account.authorizationClient.authorizeScopes(driveScopes);
    } on GoogleSignInException catch (e) {
      throw _mapSignInException(e);
    }
  }

  /// An HTTP client that injects the current Drive authorization headers.
  /// Throws [AuthRequiredException] / [AuthExpiredException] when there is
  /// no usable authorization.
  Future<http.Client> authClient() async {
    var account = _account;
    account ??= await signInSilently();
    if (account == null) throw const AuthRequiredException();
    final headers = await account.authorizationClient.authorizationHeaders(
      driveScopes,
    );
    if (headers == null) {
      _account = null;
      throw const AuthExpiredException();
    }
    return _GoogleAuthClient(http.Client(), headers);
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await _signIn.signOut();
    _account = null;
  }

  /// Revokes the app's access entirely (user must re-grant on next sign-in).
  Future<void> disconnect() async {
    await _ensureInitialized();
    await _signIn.disconnect();
    _account = null;
  }

  AppException _mapSignInException(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return const AuthRequiredException('Sign-in was cancelled.');
      case GoogleSignInExceptionCode.interrupted:
        return const AuthRequiredException('Sign-in was interrupted.');
      default:
        return const NetworkException();
    }
  }
}

/// http client that adds the Google authorization headers to every request.
class _GoogleAuthClient extends http.BaseClient {
  _GoogleAuthClient(this._inner, this._headers);

  final http.Client _inner;
  final Map<String, String> _headers;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
