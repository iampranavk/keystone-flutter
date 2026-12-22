import 'package:get_it/get_it.dart';
import 'package:keystone_flutter/core/config/app_config.dart';
import 'package:keystone_flutter/core/config/env.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/google_auth_client.dart';
import 'package:keystone_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:keystone_flutter/features/profile/data/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final supabase = Supabase.instance.client;

  // Registered first and eagerly (before any await): AuthRepository starts
  // listening for auth link errors immediately, so an expired link that
  // launched the app is not missed.
  getIt
    ..registerSingleton<SupabaseClient>(supabase)
    ..registerSingleton<AuthRepository>(
      AuthRepository(
        client: supabase,
        authRedirectUrl: AppConfig.authRedirectUrl,
        google: Env.googleWebClientId.isEmpty
            ? null
            : GoogleAuthClient(
                webClientId: Env.googleWebClientId,
                iosClientId: Env.googleIosClientId.isEmpty
                    ? null
                    : Env.googleIosClientId,
              ),
      ),
      dispose: (repository) => repository.dispose(),
    );

  final prefs = await SharedPreferences.getInstance();

  getIt
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerLazySingleton<OnboardingRepository>(
      () => OnboardingRepository(prefs),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepository(client: supabase),
    );
}
