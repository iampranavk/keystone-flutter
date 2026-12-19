part of 'forgot_password_cubit.dart';

final class ForgotPasswordState extends Equatable {
  const new({this.status = FormStatus.initial, this.errorMessage});

  final FormStatus status;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, errorMessage];
}
