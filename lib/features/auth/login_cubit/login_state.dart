part of 'login_cubit.dart';

final class LoginState extends Equatable {
  const new({this.status = FormStatus.initial, this.errorMessage});

  final FormStatus status;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, errorMessage];
}
