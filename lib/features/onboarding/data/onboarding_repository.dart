import 'package:shared_preferences/shared_preferences.dart';

class OnboardingRepository {
  new(this._prefs);

  static const _key = 'onboarding_completed';
  final SharedPreferences _prefs;

  bool get isCompleted => _prefs.getBool(_key) ?? false;

  Future<void> complete() => _prefs.setBool(_key, true);
}
