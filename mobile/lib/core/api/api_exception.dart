// ignore_for_file: use_super_parameters
// Super-parameters are not used here because each subclass sets a distinct
// `kind` via the super initializer, which cannot be combined with a
// super-parameter for `message`.
/// Base type for all Nutrivoya API errors.
///
/// Keeps raw stack traces and provider-specific error shapes out of the UI.
/// Widgets receive a human-friendly [message] and a coarse [kind] they can
/// branch on for retry / re-auth / offline handling.
class ApiException implements Exception {
  const ApiException(this.message, {this.kind = ApiErrorKind.unknown});

  final String message;
  final ApiErrorKind kind;

  @override
  String toString() => 'ApiException($kind): $message';
}

enum ApiErrorKind { auth, network, notFound, permission, server, unknown }

/// Raised when authentication fails or a session has expired.
class AuthApiException extends ApiException {
  const AuthApiException(String message)
    : super(message, kind: ApiErrorKind.auth);
}

/// Raised when the device appears to be offline or the request timed out.
class NetworkApiException extends ApiException {
  const NetworkApiException([String? message])
    : super(message ?? 'No internet connection.', kind: ApiErrorKind.network);
}

/// Raised when a requested resource (meeting, invite, etc.) does not exist.
class NotFoundApiException extends ApiException {
  const NotFoundApiException(String message)
    : super(message, kind: ApiErrorKind.notFound);
}

/// Raised when the user is not allowed to access a resource.
class PermissionApiException extends ApiException {
  const PermissionApiException(String message)
    : super(message, kind: ApiErrorKind.permission);
}
