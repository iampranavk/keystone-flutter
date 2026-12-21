part of 'login_cubit.dart';

final class LoginState extends Equatable {
  const new({this.status = FormStatus.initial, this.failure});

  final FormStatus status;
  final AuthFailure? failure;

  @override
  List<Object?> get props => [status, failure];
}
