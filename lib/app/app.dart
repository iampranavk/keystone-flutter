import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/app/router/app_router.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/theme/app_theme.dart';
import 'package:keystone_flutter/features/auth/bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/presentation/extensions/auth_failure_x.dart';
import 'package:keystone_flutter/features/onboarding/cubit/onboarding_cubit.dart';
import 'package:keystone_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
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
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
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
      onGenerateTitle: (context) => context.l10n.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: _appRouter.router,
      // Sits above every route, so link errors show whichever page is open.
      builder: (context, child) => BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) => current.linkError != null,
        listener: (context, state) {
          final error = state.linkError;
          if (error != null) {
            context.showSnackBar(error.localizedMessage(context.l10n));
          }
          // if (error == null) return;
          // // Signed-in users can't request a reset link; just inform them.
          // final signedIn = state.status == AuthStatus.authenticated;
          // context.showSnackBar(
          //   error.localizedMessage(context.l10n),
          //   action: signedIn
          //       ? null
          //       : SnackBarAction(
          //           label: context.l10n.authLinkRequestNew,
          //           onPressed: () =>
          //               _appRouter.router.go(AppRoutes.forgotPassword),
          //         ),
          // );
        },
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
