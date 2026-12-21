part of 'register_cubit.dart';

final class RegisterState extends Equatable {
  const new({
    this.status = FormStatus.initial,
    this.failure,
    this.emailConfirmationRequired = false,
  });

  final FormStatus status;
  final AuthFailure? failure;
  final bool emailConfirmationRequired;

  @override
  List<Object?> get props => [status, failure, emailConfirmationRequired];
}
