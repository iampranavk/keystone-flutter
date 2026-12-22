import 'package:equatable/equatable.dart';

enum AuthFailureType {
  /// The request didn't finish in time (offline, server unreachable).
  timeout,

  /// An unexpected error; details are logged, not shown.
  unexpected,

  /// An email link (password reset, magic link) expired or was used.
  invalidLink,

  /// Supabase rejected the request; [AuthFailure.serverMessage] says why.
  server,

  /// The user closed the Apple or Google sign-in sheet. Not an error.
  cancelled,
}

/// The one error type auth code throws. It carries a [type], not UI text,
/// so the presentation layer can show a localized message.
final class AuthFailure extends Equatable implements Exception {
  const new _(this.type, {this.serverMessage});

  const new timeout() : this._(AuthFailureType.timeout);

  const new unexpected() : this._(AuthFailureType.unexpected);

  const new invalidLink() : this._(AuthFailureType.invalidLink);

  const new cancelled() : this._(AuthFailureType.cancelled);

  /// [message] comes from Supabase (English) and is shown as is.
  const new server(String message)
    : this._(AuthFailureType.server, serverMessage: message);

  final AuthFailureType type;

  /// Only set for [AuthFailureType.server].
  final String? serverMessage;

  @override
  List<Object?> get props => [type, serverMessage];

  @override
  String toString() => 'AuthFailure(${type.name}, $serverMessage)';
}
