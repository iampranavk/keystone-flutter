part of 'reset_password_cubit.dart';

final class ResetPasswordState extends Equatable {
  const new({this.status = FormStatus.initial, this.errorMessage});

  final FormStatus status;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, errorMessage];
}
