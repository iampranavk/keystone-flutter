part of 'forgot_password_cubit.dart';

final class ForgotPasswordState extends Equatable {
  const new({this.status = FormStatus.initial, this.failure});

  final FormStatus status;
  final AuthFailure? failure;

  @override
  List<Object?> get props => [status, failure];
}
