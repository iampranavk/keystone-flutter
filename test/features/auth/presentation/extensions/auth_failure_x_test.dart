import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:keystone_flutter/features/auth/presentation/extensions/auth_failure_x.dart';
import 'package:keystone_flutter/l10n/l10n.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('AuthFailureX.localizedMessage', () {
    test('uses localized text for app-side failures', () {
      expect(
        const AuthFailure.timeout().localizedMessage(l10n),
        l10n.errorTimeout,
      );
      expect(
        const AuthFailure.unexpected().localizedMessage(l10n),
        l10n.errorUnexpected,
      );
      expect(
        const AuthFailure.invalidLink().localizedMessage(l10n),
        l10n.authErrorInvalidLink,
      );
      expect(
        const AuthFailure.cancelled().localizedMessage(l10n),
        l10n.authErrorCancelled,
      );
    });

    test("passes Supabase's message through", () {
      expect(
        const AuthFailure.server('Invalid login credentials')
            .localizedMessage(l10n),
        'Invalid login credentials',
      );
    });
  });
}
