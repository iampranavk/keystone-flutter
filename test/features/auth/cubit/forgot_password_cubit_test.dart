import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/cubit/forgot_password_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  group('ForgotPasswordCubit', () {
    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'emits submitting then success, with a trimmed email',
      setUp: () =>
          when(() => repo.sendPasswordResetEmail(any()))
              .thenAnswer((_) async {}),
      build: () => ForgotPasswordCubit(repo),
      act: (cubit) => cubit.submit(email: ' a@b.co '),
      expect: () => const [
        ForgotPasswordState(status: FormStatus.submitting),
        ForgotPasswordState(status: FormStatus.success),
      ],
      verify: (_) =>
          verify(() => repo.sendPasswordResetEmail('a@b.co')).called(1),
    );

    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'emits failure with the error message',
      setUp: () =>
          when(() => repo.sendPasswordResetEmail(any()))
              .thenThrow(const AuthFailure.server('Too many requests')),
      build: () => ForgotPasswordCubit(repo),
      act: (cubit) => cubit.submit(email: 'a@b.co'),
      expect: () => const [
        ForgotPasswordState(status: FormStatus.submitting),
        ForgotPasswordState(
          status: FormStatus.failure,
          failure: AuthFailure.server('Too many requests'),
        ),
      ],
    );
  });
}
