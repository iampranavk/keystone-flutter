import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/features/profile/data/models/profile.dart';
import 'package:keystone_flutter/features/profile/data/models/profile_failure.dart';
import 'package:keystone_flutter/features/profile/data/profile_repository.dart';

part 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  new({required this._profileRepository, required this._userId})
    : super(const ProfileState());

  final ProfileRepository _profileRepository;
  final String _userId;

  Future<void> load() async {
    emit(const ProfileState());
    try {
      final profile = await _profileRepository.fetchProfile(_userId);
      if (!isClosed) {
        emit(ProfileState(status: ProfileStatus.ready, profile: profile));
      }
    } on ProfileFailure catch (e) {
      if (!isClosed) {
        emit(ProfileState(status: ProfileStatus.loadFailure, failure: e));
      }
    }
  }

  Future<void> save(String displayName) async {
    final profile = state.profile;
    if (profile == null || state.saveStatus.isSubmitting) return;
    emit(
      ProfileState(
        status: ProfileStatus.ready,
        profile: profile,
        saveStatus: FormStatus.submitting,
      ),
    );

    try {
      final updated = await _profileRepository.updateDisplayName(
        _userId,
        displayName,
      );
      if (!isClosed) {
        emit(
          ProfileState(
            status: ProfileStatus.ready,
            profile: updated,
            saveStatus: FormStatus.success,
          ),
        );
      }
    } on ProfileFailure catch (e) {
      if (!isClosed) {
        emit(
          ProfileState(
            status: ProfileStatus.ready,
            profile: profile,
            saveStatus: FormStatus.failure,
            failure: e,
          ),
        );
      }
    }
  }
}
