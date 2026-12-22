import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:keystone_flutter/l10n/l10n.dart';

extension AuthFailureX on AuthFailure {
  /// The message to show the user, in the current language. Supabase's own
  /// messages are passed through unchanged.
  String localizedMessage(AppLocalizations l10n) => switch (type) {
    AuthFailureType.timeout => l10n.errorTimeout,
    AuthFailureType.unexpected => l10n.errorUnexpected,
    AuthFailureType.invalidLink => l10n.authErrorInvalidLink,
    AuthFailureType.server => serverMessage ?? l10n.errorUnexpected,
    AuthFailureType.cancelled => l10n.authErrorCancelled,
  };
}
