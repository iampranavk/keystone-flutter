import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/auth/cubit/magic_link_cubit.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  group('MagicLinkCubit', () {
    blocTest<MagicLinkCubit, MagicLinkState>(
      'emits submitting then success, with a trimmed email',
      setUp: () =>
          when(() => repo.sendMagicLink(any())).thenAnswer((_) async {}),
      build: () => MagicLinkCubit(repo),
      act: (cubit) => cubit.submit(email: ' a@b.co '),
      expect: () => const [
        MagicLinkState(status: FormStatus.submitting),
        MagicLinkState(status: FormStatus.success),
      ],
      verify: (_) => verify(() => repo.sendMagicLink('a@b.co')).called(1),
    );

    blocTest<MagicLinkCubit, MagicLinkState>(
      'emits failure with the error',
      setUp: () => when(() => repo.sendMagicLink(any())).thenThrow(
        const AuthFailure.server(
          'For security purposes, you can only request this after 60 seconds.',
        ),
      ),
      build: () => MagicLinkCubit(repo),
      act: (cubit) => cubit.submit(email: 'a@b.co'),
      expect: () => const [
        MagicLinkState(status: FormStatus.submitting),
        MagicLinkState(
          status: FormStatus.failure,
          failure: AuthFailure.server(
            'For security purposes, you can only request this after 60 '
            'seconds.',
          ),
        ),
      ],
    );
  });
}
