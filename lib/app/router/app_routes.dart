abstract final class AppRoutes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const home = '/home';

  /// Routes only reachable while signed out.
  static const Set<String> authRoutes = {login, register, forgotPassword};

  /// Routes a signed-in user is always moved away from.
  static const Set<String> entryRoutes = {splash, onboarding, resetPassword};
}
