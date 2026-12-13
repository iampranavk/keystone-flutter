import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  Future<void> signUpWithEmail({
    required String email,
    required String password,
  }) => _guard(() => _auth.signUp(email: email, password: password));

  Future<void> sendPasswordResetEmail(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email));

  Future<void> signOut() => _guard(_auth.signOut);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } on Exception {
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email);
}
