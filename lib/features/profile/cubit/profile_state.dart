part of 'profile_cubit.dart';

enum ProfileStatus { loading, ready, loadFailure }

final class ProfileState extends Equatable {
  const new({
    this.status = ProfileStatus.loading,
    this.profile,
    this.saveStatus = FormStatus.initial,
    this.failure,
  });

  final ProfileStatus status;
  final Profile? profile;
  final FormStatus saveStatus;

  /// Why loading or saving failed.
  final ProfileFailure? failure;

  @override
  List<Object?> get props => [status, profile, saveStatus, failure];
}
