import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/core/utils/validators.dart';
import 'package:keystone_flutter/l10n/l10n.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('Validators', () {
    test('email', () {
      final validate = Validators.email(l10n);
      expect(validate(''), l10n.validationEmailRequired);
      expect(validate('not-an-email'), l10n.validationEmailInvalid);
      expect(validate(' a@b.co '), isNull);
    });

    test('newPassword', () {
      final validate = Validators.newPassword(l10n);
      expect(validate(''), l10n.validationPasswordRequired);
      expect(
        validate('12345'),
        l10n.validationPasswordTooShort(Validators.minPasswordLength),
      );
      expect(validate('123456'), isNull);
    });

    test('matches', () {
      final validate = Validators.matches(l10n, () => 'secret');
      expect(validate('other'), l10n.validationPasswordsDoNotMatch);
      expect(validate('secret'), isNull);
    });

    test('notEmpty', () {
      final validate = Validators.notEmpty(l10n);
      expect(validate(''), l10n.validationFieldRequired);
      expect(validate('x'), isNull);
    });
  });
}
