import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:math' hide log;

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:keystone_flutter/features/auth/data/google_auth_client.dart';
import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum SignUpResult { signedIn, emailConfirmationRequired }

/// Shows Apple's sign-in sheet. Replaceable in tests.
typedef AppleCredentialRequest =
    Future<AuthorizationCredentialAppleID> Function({required String nonce});

Future<AuthorizationCredentialAppleID> _defaultAppleCredentialRequest({
  required String nonce,
}) => SignInWithApple.getAppleIDCredential(
  scopes: const [
    AppleIDAuthorizationScopes.email,
    AppleIDAuthorizationScopes.fullName,
  ],
  nonce: nonce,
);

class AuthRepository {
  new({
    required SupabaseClient client,
    required this._authRedirectUrl,
    this._timeout = const Duration(seconds: 15),
    this._requestAppleCredential = _defaultAppleCredentialRequest,
    this._google,
  }) : _auth = client.auth {
    // Listen from construction, so an invalid link that cold-started the
    // app is kept until the UI subscribes to [linkErrors].
    _authEventsSubscription = _auth.onAuthStateChange.listen(
      (_) {},
      onError: _onAuthEventError,
    );
  }

  final GoTrueClient _auth;
  final String _authRedirectUrl;
  final Duration _timeout;
  final AppleCredentialRequest _requestAppleCredential;

  /// Null when Google sign-in isn't configured.
  final GoogleAuthClient? _google;
  final _linkErrors = StreamController<AuthFailure>();
  late final StreamSubscription<AuthState> _authEventsSubscription;

  /// Emits the restored session first, then every auth change.
  Stream<AppUser?> get user => _auth.onAuthStateChange.map((state) {
    final user = state.session?.user;
    return user == null ? null : _toAppUser(user);
  });

  /// Emits the user when they open a password-reset link. Supabase has
  /// already signed them in at this point; they must now set a new password.
  Stream<AppUser> get passwordRecovery => _auth.onAuthStateChange
      .where(
        (state) =>
            state.event == AuthChangeEvent.passwordRecovery &&
            state.session != null,
      )
      .map((state) => _toAppUser(state.session!.user));

  /// Emits when an auth link (password reset or magic link) can't be used,
  /// usually because it expired or was already used.
  /// Single-subscription: errors are buffered until the first listener.
  Stream<AuthFailure> get linkErrors => _linkErrors.stream;

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _guard(
      () => _auth.signUp(email: email, password: password),
    );
    return response.session == null
        ? SignUpResult.emailConfirmationRequired
        : SignUpResult.signedIn;
  }

  /// Emails a one-time sign-in link that deep-links back into the app.
  /// Opening it signs the user in; if the email has no account yet, one is
  /// created (passwordless sign-up).
  Future<void> sendMagicLink(String email) => _guard(
    () => _auth.signInWithOtp(email: email, emailRedirectTo: _authRedirectUrl),
  );

  /// Native Sign in with Apple: Apple's sheet returns an ID token, which
  /// Supabase exchanges for a session. Throws [AuthFailure.cancelled] if the
  /// user closes the sheet.
  Future<void> signInWithApple() async {
    // The nonce ties Apple's token to this request so it can't be replayed:
    // Apple gets its SHA-256 hash, Supabase gets the raw value to compare.
    final rawNonce = _generateNonce();
    final credential = await _appleCredential(
      sha256.convert(utf8.encode(rawNonce)).toString(),
    );
    final idToken = credential.identityToken;
    if (idToken == null) throw const AuthFailure.unexpected();

    await _guard(
      () => _auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      ),
    );

    // Apple shares the user's name only on the very first sign-in, and not
    // in the ID token, so save it now. A database trigger copies it into
    // the profile.
    final fullName = [
      credential.givenName,
      credential.familyName,
    ].whereType<String>().join(' ').trim();
    if (fullName.isNotEmpty) await _saveFullName(fullName);
  }

  /// Native Google sign-in: Google's account picker returns an ID token,
  /// which Supabase exchanges for a session. Google includes the user's name
  /// in the token, so the profile trigger picks it up on sign-up.
  /// Throws [AuthFailure.cancelled] if the user closes the picker.
  Future<void> signInWithGoogle() async {
    final google = _google;
    if (google == null) throw const AuthFailure.unexpected();

    final tokens = await _googleTokens(google);
    await _guard(
      () => _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: tokens.idToken,
        accessToken: tokens.accessToken,
      ),
    );
  }

  /// Sends a reset link that deep-links back into the app.
  Future<void> sendPasswordResetEmail(String email) => _guard(
    () => _auth.resetPasswordForEmail(email, redirectTo: _authRedirectUrl),
  );

  /// Sets a new password for the signed-in (or recovering) user.
  Future<void> updatePassword(String password) =>
      _guard(() => _auth.updateUser(UserAttributes(password: password)));

  /// Maps every failure to [AuthFailure] so callers handle one type,
  /// and guarantees a request never hangs the UI.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_timeout);
    } on AuthException catch (e) {
      throw AuthFailure.server(e.message);
    } on TimeoutException {
      throw const AuthFailure.timeout();
    } on Object catch (e, s) {
      log('AuthRepository', error: e, stackTrace: s);
      throw const AuthFailure.unexpected();
    }
  }

  /// No timeout here: the user may take their time on Apple's sheet.
  Future<AuthorizationCredentialAppleID> _appleCredential(
    String hashedNonce,
  ) async {
    try {
      return await _requestAppleCredential(nonce: hashedNonce);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const AuthFailure.cancelled();
      }
      log('AuthRepository: Apple sign-in failed', error: e);
      throw const AuthFailure.unexpected();
    } on Object catch (e, s) {
      log('AuthRepository: Apple sign-in failed', error: e, stackTrace: s);
      throw const AuthFailure.unexpected();
    }
  }

  Future<void> signOut() async {
    await _guard(_auth.signOut);
    // Best effort: lets the user pick a different Google account next time.
    try {
      await _google?.signOut();
    } on Object catch (e) {
      log('AuthRepository: Google sign-out failed', error: e);
    }
  }

  /// No timeout here: the user may take their time choosing an account.
  Future<GoogleTokens> _googleTokens(GoogleAuthClient google) async {
    try {
      return await google.signIn();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure.cancelled();
      }
      log('AuthRepository: Google sign-in failed', error: e);
      throw const AuthFailure.unexpected();
    } on Object catch (e, s) {
      log('AuthRepository: Google sign-in failed', error: e, stackTrace: s);
      throw const AuthFailure.unexpected();
    }
  }

  /// Best effort: the user is already signed in, so a failure here only
  /// means the profile starts without a name.
  Future<void> _saveFullName(String fullName) async {
    try {
      await _guard(
        () => _auth.updateUser(UserAttributes(data: {'full_name': fullName})),
      );
    } on AuthFailure catch (e) {
      log('AuthRepository: could not save name', error: e);
    }
  }

  static String _generateNonce() {
    final random = Random.secure();
    return base64Url.encode(List<int>.generate(32, (_) => random.nextInt(256)));
  }

  Future<void> dispose() async {
    await _authEventsSubscription.cancel();
    // close() only completes once the stream has been listened to.
    unawaited(_linkErrors.close());
  }

  void _onAuthEventError(Object error, StackTrace stackTrace) {
    // Errors parsed from a link's URL (e.g. error_code=otp_expired) are
    // thrown as a plain AuthException. API and network failures use
    // subclasses, so they are not reported as link errors.
    if (error.runtimeType == AuthException) {
      _linkErrors.add(const AuthFailure.invalidLink());
    }
  }

  AppUser _toAppUser(User user) => AppUser(id: user.id, email: user.email);
}
