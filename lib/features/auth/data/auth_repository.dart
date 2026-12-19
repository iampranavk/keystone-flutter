import 'dart:async';
import 'dart:developer';

import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum SignUpResult { signedIn, emailConfirmationRequired }

class AuthRepository {
  new({
    required SupabaseClient client,
    this._timeout = const Duration(seconds: 15),
  }) : _auth = client.auth;

  final GoTrueClient _auth;
  final Duration _timeout;

  /// Emits the restored session first, then every auth change.
  Stream<AppUser?> get user =>
      _auth.onAuthStateChange.map((state) => _toAppUser(state.session?.user));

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

  Future<void> sendPasswordResetEmail(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email));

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

  AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email);
}
