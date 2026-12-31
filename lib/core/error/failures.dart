import 'package:equatable/equatable.dart';

/// Base typed failure surfaced by repositories and cubits.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  /// Maps an arbitrary thrown [error] into a typed [Failure].
  factory Failure.from(Object error) {
    if (error is Failure) return error;
    return UnexpectedFailure(error.toString());
  }

  @override
  List<Object?> get props => [message];
}

/// Persistence or Drift query failure.
final class DatabaseFailure extends Failure {
  const DatabaseFailure([super.message = 'Could not read or save data.']);
}

/// Requested record does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Record not found.']);
}

/// Fallback for unexpected runtime errors.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Something went wrong.']);
}
