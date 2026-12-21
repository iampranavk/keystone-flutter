import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/app/app.dart';
import 'package:keystone_flutter/app/bloc_observer.dart';
import 'package:keystone_flutter/app/di/injection.dart';
import 'package:keystone_flutter/core/config/env.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:keystone_flutter/features/profile/data/profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();

  Env.validate();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );
  await configureDependencies();

  runApp(
    KeystoneApp(
      authRepository: getIt<AuthRepository>(),
      onboardingRepository: getIt<OnboardingRepository>(),
      profileRepository: getIt<ProfileRepository>(),
    ),
  );
}
