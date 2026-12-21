import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/cubit/reset_password_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  group('ResetPasswordCubit', () {
    blocTest<ResetPasswordCubit, ResetPasswordState>(
      'emits submitting then success',
      setUp: () =>
          when(() => repo.updatePassword(any())).thenAnswer((_) async {}),
      build: () => ResetPasswordCubit(repo),
      act: (cubit) => cubit.submit(password: 'new-secret'),
      expect: () => const [
        ResetPasswordState(status: FormStatus.submitting),
        ResetPasswordState(status: FormStatus.success),
      ],
      verify: (_) => verify(() => repo.updatePassword('new-secret')).called(1),
    );

    blocTest<ResetPasswordCubit, ResetPasswordState>(
      'emits failure with the error message',
      setUp: () => when(() => repo.updatePassword(any())).thenThrow(
        const AuthFailure.server(
          'New password should be different from the old password.',
        ),
      ),
      build: () => ResetPasswordCubit(repo),
      act: (cubit) => cubit.submit(password: 'same-secret'),
      expect: () => const [
        ResetPasswordState(status: FormStatus.submitting),
        ResetPasswordState(
          status: FormStatus.failure,
          failure: AuthFailure.server(
            'New password should be different from the old password.',
          ),
        ),
      ],
    );
  });
}
