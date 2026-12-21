import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/profile/cubit/profile_cubit.dart';
import 'package:keystone_flutter/features/profile/data/models/profile.dart';
import 'package:keystone_flutter/features/profile/data/models/profile_failure.dart';
import 'package:keystone_flutter/features/profile/data/profile_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepository extends Mock implements ProfileRepository;

void main() {
  late ProfileRepository repo;
  const userId = 'user-1';
  const profile = Profile(id: userId, displayName: 'Pranav');
  const renamed = Profile(id: userId, displayName: 'Pranav K');

  setUp(() => repo = _MockProfileRepository());

  ProfileCubit build() => ProfileCubit(profileRepository: repo, userId: userId);

  group('ProfileCubit', () {
    blocTest<ProfileCubit, ProfileState>(
      'loads the profile',
      setUp: () =>
          when(() => repo.fetchProfile(userId))
              .thenAnswer((_) async => profile),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        ProfileState(),
        ProfileState(status: ProfileStatus.ready, profile: profile),
      ],
    );

    blocTest<ProfileCubit, ProfileState>(
      'reports a load failure',
      setUp: () =>
          when(() => repo.fetchProfile(userId))
              .thenThrow(const ProfileFailure.timeout()),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        ProfileState(),
        ProfileState(
          status: ProfileStatus.loadFailure,
          failure: ProfileFailure.timeout(),
        ),
      ],
    );

    blocTest<ProfileCubit, ProfileState>(
      'saves the display name',
      setUp: () =>
          when(() => repo.updateDisplayName(userId, 'Pranav K'))
              .thenAnswer((_) async => renamed),
      build: build,
      seed: () =>
          const ProfileState(status: ProfileStatus.ready, profile: profile),
      act: (cubit) => cubit.save('Pranav K'),
      expect: () => const [
        ProfileState(
          status: ProfileStatus.ready,
          profile: profile,
          saveStatus: FormStatus.submitting,
        ),
        ProfileState(
          status: ProfileStatus.ready,
          profile: renamed,
          saveStatus: FormStatus.success,
        ),
      ],
    );

    blocTest<ProfileCubit, ProfileState>(
      'keeps the old profile when saving fails',
      setUp: () =>
          when(() => repo.updateDisplayName(userId, any()))
              .thenThrow(const ProfileFailure.server('value too long')),
      build: build,
      seed: () =>
          const ProfileState(status: ProfileStatus.ready, profile: profile),
      act: (cubit) => cubit.save('x'),
      expect: () => const [
        ProfileState(
          status: ProfileStatus.ready,
          profile: profile,
          saveStatus: FormStatus.submitting,
        ),
        ProfileState(
          status: ProfileStatus.ready,
          profile: profile,
          saveStatus: FormStatus.failure,
          failure: ProfileFailure.server('value too long'),
        ),
      ],
    );

    blocTest<ProfileCubit, ProfileState>(
      'does nothing when saving before the profile has loaded',
      build: build,
      act: (cubit) => cubit.save('Pranav'),
      expect: () => const <ProfileState>[],
    );

    blocTest<ProfileCubit, ProfileState>(
      'retrying after a failure shows loading again',
      setUp: () =>
          when(() => repo.fetchProfile(userId))
              .thenAnswer((_) async => profile),
      build: build,
      seed: () => const ProfileState(
        status: ProfileStatus.loadFailure,
        failure: ProfileFailure.timeout(),
      ),
      act: (cubit) => cubit.load(),
      expect: () => const [
        ProfileState(),
        ProfileState(status: ProfileStatus.ready, profile: profile),
      ],
    );
  });
}
