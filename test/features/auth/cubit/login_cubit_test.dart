import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/cubit/login_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  void stubSignIn(Future<void> Function() answer) {
    when(
      () => repo.signInWithEmail(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  group('LoginCubit', () {
    blocTest<LoginCubit, LoginState>(
      'emits submitting then success, with a trimmed email',
      setUp: () => stubSignIn(() async {}),
      build: () => LoginCubit(repo),
      act: (cubit) => cubit.submit(email: ' a@b.co ', password: 'secret'),
      expect: () => const [
        LoginState(status: FormStatus.submitting),
        LoginState(status: FormStatus.success),
      ],
      verify: (_) => verify(
        () => repo.signInWithEmail(email: 'a@b.co', password: 'secret'),
      ).called(1),
    );

    blocTest<LoginCubit, LoginState>(
      'emits failure with the error message',
      setUp: () => stubSignIn(
        () => throw const AuthFailure.server('Invalid login credentials'),
      ),
      build: () => LoginCubit(repo),
      act: (cubit) => cubit.submit(email: 'a@b.co', password: 'wrong'),
      expect: () => const [
        LoginState(status: FormStatus.submitting),
        LoginState(
          status: FormStatus.failure,
          failure: AuthFailure.server('Invalid login credentials'),
        ),
      ],
    );
  });
}
