import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/cubit/register_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  void stubSignUp(Future<SignUpResult> Function() answer) {
    when(
      () => repo.signUpWithEmail(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  group('RegisterCubit', () {
    blocTest<RegisterCubit, RegisterState>(
      'emits success when signed in immediately',
      setUp: () => stubSignUp(() async => SignUpResult.signedIn),
      build: () => RegisterCubit(repo),
      act: (cubit) => cubit.submit(email: ' a@b.co ', password: 'secret'),
      expect: () => const [
        RegisterState(status: FormStatus.submitting),
        RegisterState(status: FormStatus.success),
      ],
      verify: (_) => verify(
        () => repo.signUpWithEmail(email: 'a@b.co', password: 'secret'),
      ).called(1),
    );

    blocTest<RegisterCubit, RegisterState>(
      'flags email confirmation when no session is returned',
      setUp: () =>
          stubSignUp(() async => SignUpResult.emailConfirmationRequired),
      build: () => RegisterCubit(repo),
      act: (cubit) => cubit.submit(email: 'a@b.co', password: 'secret'),
      expect: () => const [
        RegisterState(status: FormStatus.submitting),
        RegisterState(
          status: FormStatus.success,
          emailConfirmationRequired: true,
        ),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      'emits failure with the error message',
      setUp: () => stubSignUp(
        () => throw const AuthFailure.server('User already registered'),
      ),
      build: () => RegisterCubit(repo),
      act: (cubit) => cubit.submit(email: 'a@b.co', password: 'secret'),
      expect: () => const [
        RegisterState(status: FormStatus.submitting),
        RegisterState(
          status: FormStatus.failure,
          failure: AuthFailure.server('User already registered'),
        ),
      ],
    );
  });
}
