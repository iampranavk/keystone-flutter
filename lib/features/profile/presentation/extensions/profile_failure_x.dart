import 'package:keystone_flutter/features/profile/data/models/profile_failure.dart';
import 'package:keystone_flutter/l10n/l10n.dart';

extension ProfileFailureX on ProfileFailure {
  /// The message to show the user, in the current language.
  String localizedMessage(AppLocalizations l10n) => switch (type) {
    ProfileFailureType.timeout => l10n.errorTimeout,
    ProfileFailureType.unexpected => l10n.errorUnexpected,
    ProfileFailureType.server => serverMessage ?? l10n.errorUnexpected,
  };
}
