abstract final class AppRoutes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const home = '/home';
  static const register = '/register';

  /// Routes only reachable while signed out.
  static const Set<String> authRoutes = {login, register};
}
