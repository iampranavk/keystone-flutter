/// Compile-time environment values, supplied via
/// `--dart-define-from-file=env.json`.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Fails fast with a clear message instead of a cryptic Supabase error.
  static void validate() {
    if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
      throw StateError(
        'Missing Supabase config. Run with '
        '--dart-define-from-file=env.json (see env.example.json).',
      );
    }
  }

  /// Shows "Sign in with Apple" on iOS. Turn on once the capability and
  /// the Supabase Apple provider are set up (see README).
  static const appleSignInEnabled = bool.fromEnvironment('APPLE_SIGN_IN');

  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Required for Google sign-in on iOS.
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
}
