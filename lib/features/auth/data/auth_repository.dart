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
  }) : _auth = client.auth;

  final GoTrueClient _auth;
  final String _authRedirectUrl;
  final Duration _timeout;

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
      throw AuthFailure(e.message);
    } on TimeoutException {
      throw const AuthFailure('Request timed out. Check your connection.');
    } on Object catch (e, s) {
      log('AuthRepository', error: e, stackTrace: s);
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  AppUser _toAppUser(User user) => AppUser(id: user.id, email: user.email);
}
