/// Typed exceptions for the data layer, with user-friendly messages that
/// never expose tokens, credentials, or raw backend details.
abstract class AppException implements Exception {
  const AppException();

  /// Safe, human-readable message suitable for a SnackBar or dialog.
  String get userMessage;
}

/// No signed-in Google account, or Drive scope was never granted.
class AuthRequiredException extends AppException {
  const AuthRequiredException([this.detail = '']);

  final String detail;

  @override
  String get userMessage =>
      'Please connect your Google account to access your records.';
}

/// The stored authorization expired or was revoked by the user.
class AuthExpiredException extends AppException {
  const AuthExpiredException();

  @override
  String get userMessage =>
      'Your Google session expired. Please reconnect your account.';
}

/// A Google Drive API failure that is not auth or network related.
class DriveException extends AppException {
  const DriveException(this.detail);

  final String detail;

  @override
  String get userMessage =>
      'Google Drive could not complete that action. Please try again.';
}

/// No connectivity or a transient transport failure.
class NetworkException extends AppException {
  const NetworkException();

  @override
  String get userMessage =>
      'No internet connection. Check your connection and try again.';
}

/// The requested record or file does not exist (or was trashed/renamed).
class NotFoundException extends AppException {
  const NotFoundException(this.what);

  final String what;

  @override
  String get userMessage => '$what could not be found. It may have been '
      'deleted or moved in Google Drive.';
}

/// Local validation failed before any network call was made.
class ValidationException extends AppException {
  const ValidationException(this.userMessage);

  @override
  final String userMessage;
}

/// Maps any thrown object to a safe message for the UI.
String userMessageOf(Object error) {
  if (error is AppException) return error.userMessage;
  return 'Something went wrong. Please try again.';
}
