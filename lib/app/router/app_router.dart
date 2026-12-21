import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:keystone_flutter/app/router/app_routes.dart';
import 'package:keystone_flutter/app/router/not_found_page.dart';
import 'package:keystone_flutter/app/router/stream_listenable.dart';
import 'package:keystone_flutter/features/auth/bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/auth/presentation/forgot_password_page.dart';
import 'package:keystone_flutter/features/auth/presentation/login_page.dart';
import 'package:keystone_flutter/features/auth/presentation/magic_link_page.dart';
import 'package:keystone_flutter/features/auth/presentation/register_page.dart';
import 'package:keystone_flutter/features/auth/presentation/reset_password_page.dart';
import 'package:keystone_flutter/features/home/presentation/home_page.dart';
import 'package:keystone_flutter/features/onboarding/cubit/onboarding_cubit.dart';
import 'package:keystone_flutter/features/onboarding/presentation/onboarding_page.dart';
import 'package:keystone_flutter/features/profile/presentation/profile_page.dart';
import 'package:keystone_flutter/features/splash/presentation/splash_page.dart';

class AppRouter {
  new({required AuthBloc authBloc, required OnboardingCubit onboardingCubit})
    : _authBloc = authBloc,
      _onboardingCubit = onboardingCubit,
      _refresh = StreamListenable([authBloc.stream, onboardingCubit.stream]);

  final AuthBloc _authBloc;
  final OnboardingCubit _onboardingCubit;
  final StreamListenable _refresh;

  late final GoRouter router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: _refresh,
    redirect: _redirect,
    debugLogDiagnostics: kDebugMode,
    errorBuilder: (context, state) => const NotFoundPage(),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.magicLink,
        builder: (context, state) => const MagicLinkPage(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfilePage(),
      ),
    ],
  );

  String? _redirect(BuildContext context, GoRouterState state) {
    final status = _authBloc.state.status;
    final location = state.matchedLocation;

    String? goTo(String route) => location == route ? null : route;

    if (status == AuthStatus.unknown) return goTo(AppRoutes.splash);
    // Opened a reset link: nothing else is reachable until the new
    // password is set (or the user cancels and is signed out).
    if (status == AuthStatus.passwordRecovery) {
      return goTo(AppRoutes.resetPassword);
    }
    if (!_onboardingCubit.state) return goTo(AppRoutes.onboarding);

    final onAuthRoute = AppRoutes.authRoutes.contains(location);

    if (status == AuthStatus.unauthenticated) {
      return onAuthRoute ? null : AppRoutes.login;
    }

    // Authenticated: keep the user out of auth and entry screens.
    if (onAuthRoute || AppRoutes.entryRoutes.contains(location)) {
      return AppRoutes.home;
    }
    return null;
  }

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}
