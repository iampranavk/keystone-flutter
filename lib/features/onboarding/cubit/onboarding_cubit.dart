import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/features/onboarding/data/onboarding_repository.dart';

/// State is `true` once onboarding has been completed.
class OnboardingCubit extends Cubit<bool> {
  new(this._repository) : super(_repository.isCompleted);

  final OnboardingRepository _repository;

  Future<void> complete() async {
    await _repository.complete();
    emit(true);
  }
}
