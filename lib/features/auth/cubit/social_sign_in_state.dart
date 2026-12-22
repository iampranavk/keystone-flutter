part of 'social_sign_in_cubit.dart';

final class SocialSignInState extends Equatable {
  const new({this.status = FormStatus.initial, this.failure});

  final FormStatus status;
  final AuthFailure? failure;

  @override
  List<Object?> get props => [status, failure];
}
