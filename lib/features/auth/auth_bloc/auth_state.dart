part of 'auth_bloc.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

final class AuthState extends Equatable {
  const new _({this.status = AuthStatus.unknown, this.user});

  const new unknown() : this._();

  const new authenticated(AppUser user)
    : this._(status: AuthStatus.authenticated, user: user);

  const new unauthenticated() : this._(status: AuthStatus.unauthenticated);

  final AuthStatus status;
  final AppUser? user;

  @override
  List<Object?> get props => [status, user];
}
