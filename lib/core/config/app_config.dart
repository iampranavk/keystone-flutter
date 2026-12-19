/// App-wide constants that are not environment specific.
abstract final class AppConfig {
  /// Custom URL scheme used for auth deep links (password reset, and later
  /// magic links and OAuth). Rename it for your app, then update
  /// `ios/Runner/Info.plist`, `android/app/src/main/AndroidManifest.xml`
  /// and `additional_redirect_urls` in `supabase/config.jsonc` to match.
  static const deepLinkScheme = 'com.pranavk.keystone';

  /// Where Supabase sends users back to after they open an auth email.
  static const authRedirectUrl = '$deepLinkScheme://login-callback';
}
