import 'package:flutter/foundation.dart';
import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum SignUpResult { signedIn, emailConfirmationRequired }

class AuthRepository {
  new({required SupabaseClient client}) : _auth = client.auth;

  final GoTrueClient _auth;

  /// Emits the restored session first, then every auth change.
  Stream<AppUser?> get user =>
      _auth.onAuthStateChange.map((state) => _toAppUser(state.session?.user));

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  Future<void> sendPasswordResetEmail(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email));

  Future<void> signOut() => _guard(_auth.signOut);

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

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on Object catch (e, s) {
      debugPrint('AuthRepository: $e\n$s');
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email);
}
