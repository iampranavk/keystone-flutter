import 'package:flutter/widgets.dart';
import 'package:keystone_flutter/l10n/gen/app_localizations.dart';

export 'package:keystone_flutter/l10n/gen/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  /// Strings for the current locale, e.g. `context.l10n.loginTitle`.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
