/// Base class for expected domain and repository failures.
sealed class DomainException implements Exception {
  const DomainException(this.message, {this.code = 'domain_error'});

  final String message;
  final String code;

  @override
  String toString() => '$runtimeType($code): $message';
}

final class ValidationException extends DomainException {
  const ValidationException(super.message, {super.code = 'validation_error'});
}

final class AuthenticationException extends DomainException {
  const AuthenticationException(super.message, {super.code = 'auth_error'});
}

final class AuthorizationException extends DomainException {
  const AuthorizationException(super.message, {super.code = 'forbidden'});
}

final class NotFoundException extends DomainException {
  const NotFoundException(super.message, {super.code = 'not_found'});
}

final class InvalidStateTransitionException extends DomainException {
  const InvalidStateTransitionException(
    super.message, {
    super.code = 'invalid_state_transition',
  });
}

final class BackendUnavailableException extends DomainException {
  const BackendUnavailableException(
    super.message, {
    super.code = 'backend_unavailable',
  });
}
