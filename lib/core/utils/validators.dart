import 'package:flutter/widgets.dart';
import 'package:keystone_flutter/l10n/l10n.dart';

/// Form validators with localized messages. Each takes the current
/// [AppLocalizations], e.g. `validator: Validators.email(context.l10n)`.
abstract final class Validators {
  /// Supabase's default minimum password length.
  static const minPasswordLength = 6;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static FormFieldValidator<String> email(AppLocalizations l10n) => (value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return l10n.validationEmailRequired;
    if (!_emailRegex.hasMatch(email)) return l10n.validationEmailInvalid;
    return null;
  };

  /// For choosing a password (sign-up, reset).
  static FormFieldValidator<String> newPassword(AppLocalizations l10n) =>
      (value) {
        if (value == null || value.isEmpty) {
          return l10n.validationPasswordRequired;
        }
        if (value.length < minPasswordLength) {
          return l10n.validationPasswordTooShort(minPasswordLength);
        }
        return null;
      };

  /// Validates that a field equals another, e.g. "confirm password".
  /// [other] is read at validation time, so pass a getter.
  static FormFieldValidator<String> matches(
    AppLocalizations l10n,
    String Function() other,
  ) =>
      (value) => value == other() ? null : l10n.validationPasswordsDoNotMatch;

  static FormFieldValidator<String> notEmpty(AppLocalizations l10n) =>
      (value) => (value == null || value.isEmpty)
      ? l10n.validationFieldRequired
      : null;
}
