import 'package:get_it/get_it.dart';
import 'package:keystone_flutter/core/config/app_config.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();

  getIt
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<SupabaseClient>(Supabase.instance.client);

  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepository(
      client: getIt<SupabaseClient>(),
      authRedirectUrl: AppConfig.authRedirectUrl,
    ),
  );

  getIt.registerLazySingleton<OnboardingRepository>(
    () => OnboardingRepository(getIt<SharedPreferences>()),
  );
}
