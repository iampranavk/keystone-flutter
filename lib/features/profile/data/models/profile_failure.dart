import 'package:equatable/equatable.dart';

enum ProfileFailureType {
  /// The request didn't finish in time (offline, server unreachable).
  timeout,

  /// An unexpected error; details are logged, not shown.
  unexpected,

  /// The database rejected the request; [ProfileFailure.serverMessage]
  /// says why.
  server,
}

final class ProfileFailure extends Equatable implements Exception {
  const new _(this.type, {this.serverMessage});

  const new timeout() : this._(ProfileFailureType.timeout);

  const new unexpected() : this._(ProfileFailureType.unexpected);

  const new server(String message)
    : this._(ProfileFailureType.server, serverMessage: message);

  final ProfileFailureType type;

  /// Only set for [ProfileFailureType.server].
  final String? serverMessage;

  @override
  List<Object?> get props => [type, serverMessage];

  @override
  String toString() => 'ProfileFailure(${type.name}, $serverMessage)';
}
