import 'dart:async';
import 'dart:developer';

import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum SignUpResult { signedIn, emailConfirmationRequired }

class AuthRepository {
  new({
    required SupabaseClient client,
    required this._authRedirectUrl,
    this._timeout = const Duration(seconds: 15),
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

  /// Emits when an auth link (password reset now; magic link and OAuth
  /// later) can't be used, usually because it expired or was already used.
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

  /// Sends a reset link that deep-links back into the app.
  Future<void> sendPasswordResetEmail(String email) => _guard(
    () => _auth.resetPasswordForEmail(email, redirectTo: _authRedirectUrl),
  );

  /// Sets a new password for the signed-in (or recovering) user.
  Future<void> updatePassword(String password) =>
      _guard(() => _auth.updateUser(UserAttributes(password: password)));

  Future<void> signOut() => _guard(_auth.signOut);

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
