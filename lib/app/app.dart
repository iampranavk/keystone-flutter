import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/app/router/app_router.dart';
import 'package:keystone_flutter/features/auth/auth_bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/onboarding/cubit/onboarding_cubit.dart';
import 'package:keystone_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:material_ui/material_ui.dart';

class KeystoneApp extends StatelessWidget {
  const new({
    required this.authRepository,
    required this.onboardingRepository,
    super.key,
  });

  final AuthRepository authRepository;
  final OnboardingRepository onboardingRepository;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final currentFocus = FocusScope.of(context);
        if (!currentFocus.hasPrimaryFocus &&
            currentFocus.focusedChild != null) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
      },
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider.value(value: authRepository),
          RepositoryProvider.value(value: onboardingRepository),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) =>
                  AuthBloc(authRepository: authRepository)
                    ..add(const AuthSubscriptionRequested()),
            ),
            BlocProvider(create: (_) => OnboardingCubit(onboardingRepository)),
          ],
          child: const _AppView(),
        ),
      ),
    );
  }
}

class _AppView extends StatefulWidget {
  const new();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(
      authBloc: context.read<AuthBloc>(),
      onboardingCubit: context.read<OnboardingCubit>(),
    );
  }

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Keystone',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: _appRouter.router,
    );
  }
}
