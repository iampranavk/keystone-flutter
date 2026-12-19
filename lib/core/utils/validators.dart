abstract final class Validators {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(email)) return 'Enter a valid email';
    return null;
  }

  /// For sign-up: matches Supabase's default minimum length.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Use at least 6 characters';
    return null;
  }

  /// Validates that a field equals another, e.g. "confirm password".
  /// [other] is read at validation time, so pass a getter.
  static String? Function(String?) matches(
    String Function() other, {
    String message = 'Passwords do not match',
  }) =>
      (value) => value == other() ? null : message;

  static String? notEmpty(String? value) =>
      (value == null || value.isEmpty) ? 'This field is required' : null;
}
