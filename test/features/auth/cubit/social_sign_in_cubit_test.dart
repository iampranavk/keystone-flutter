import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/cubit/social_sign_in_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  group('SocialSignInCubit.signInWithApple', () {
    blocTest<SocialSignInCubit, SocialSignInState>(
      'emits submitting then success',
      setUp: () => when(() => repo.signInWithApple()).thenAnswer((_) async {}),
      build: () => SocialSignInCubit(repo),
      act: (cubit) => cubit.signInWithApple(),
      expect: () => const [
        SocialSignInState(status: FormStatus.submitting),
        SocialSignInState(status: FormStatus.success),
      ],
    );

    blocTest<SocialSignInCubit, SocialSignInState>(
      'goes back to idle when the user cancels',
      setUp: () =>
          when(() => repo.signInWithApple())
              .thenThrow(const AuthFailure.cancelled()),
      build: () => SocialSignInCubit(repo),
      act: (cubit) => cubit.signInWithApple(),
      expect: () => const [
        SocialSignInState(status: FormStatus.submitting),
        SocialSignInState(),
      ],
    );

    blocTest<SocialSignInCubit, SocialSignInState>(
      'emits failure with the error',
      setUp: () => when(() => repo.signInWithApple()).thenThrow(
        const AuthFailure.server('Unacceptable audience in id_token'),
      ),
      build: () => SocialSignInCubit(repo),
      act: (cubit) => cubit.signInWithApple(),
      expect: () => const [
        SocialSignInState(status: FormStatus.submitting),
        SocialSignInState(
          status: FormStatus.failure,
          failure: AuthFailure.server('Unacceptable audience in id_token'),
        ),
      ],
    );
  });

  group('SocialSignInCubit.signInWithGoogle', () {
    blocTest<SocialSignInCubit, SocialSignInState>(
      'emits submitting then success',
      setUp: () => when(() => repo.signInWithGoogle()).thenAnswer((_) async {}),
      build: () => SocialSignInCubit(repo),
      act: (cubit) => cubit.signInWithGoogle(),
      expect: () => const [
        SocialSignInState(status: FormStatus.submitting),
        SocialSignInState(status: FormStatus.success),
      ],
    );

    blocTest<SocialSignInCubit, SocialSignInState>(
      'goes back to idle when the user cancels',
      setUp: () =>
          when(() => repo.signInWithGoogle())
              .thenThrow(const AuthFailure.cancelled()),
      build: () => SocialSignInCubit(repo),
      act: (cubit) => cubit.signInWithGoogle(),
      expect: () => const [
        SocialSignInState(status: FormStatus.submitting),
        SocialSignInState(),
      ],
    );
  });
}
