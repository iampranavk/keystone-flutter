part of 'register_cubit.dart';

final class RegisterState extends Equatable {
  const new({
    this.status = FormStatus.initial,
    this.errorMessage,
    this.emailConfirmationRequired = false,
  });

  final FormStatus status;
  final String? errorMessage;
  final bool emailConfirmationRequired;

  @override
  List<Object?> get props => [status, errorMessage, emailConfirmationRequired];
}
