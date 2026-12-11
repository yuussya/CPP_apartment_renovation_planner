import 'package:flutter_test/flutter_test.dart';

import 'package:apartment_renovation_planner/core/utils/validators.dart';
import 'package:apartment_renovation_planner/features/auth/data/app_user.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty and malformed values', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('   '), isNotNull);
      expect(Validators.email('user'), isNotNull);
      expect(Validators.email('user@'), isNotNull);
      expect(Validators.email('user@example'), isNotNull);
      expect(Validators.email('@example.com'), isNotNull);
    });

    test('accepts valid addresses', () {
      expect(Validators.email('name@example.com'), isNull);
      expect(Validators.email(' first.last+tag@mail.example.org '), isNull);
    });
  });

  group('Validators.name', () {
    test('is required and bounded', () {
      expect(Validators.name(null), isNotNull);
      expect(Validators.name(' '), isNotNull);
      expect(Validators.name('A'), isNotNull);
      expect(Validators.name('A' * 51), isNotNull);
      expect(Validators.name('Yulia'), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('enforces length, letters and digits', () {
      expect(Validators.newPassword(''), isNotNull);
      expect(Validators.newPassword('abc123'), isNotNull); // < 8
      expect(Validators.newPassword('abcdefgh'), isNotNull); // no digit
      expect(Validators.newPassword('12345678'), isNotNull); // no letter
      expect(Validators.newPassword('abcd1234'), isNull);
    });

    test('optionalNewPassword allows empty value', () {
      expect(Validators.optionalNewPassword(''), isNull);
      expect(Validators.optionalNewPassword('short1'), isNotNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('must match the original', () {
      expect(Validators.confirmPassword('', 'abcd1234'), isNotNull);
      expect(Validators.confirmPassword('abcd12345', 'abcd1234'), isNotNull);
      expect(Validators.confirmPassword('abcd1234', 'abcd1234'), isNull);
    });
  });

  group('Validators.optionalHttpsUrl', () {
    test('accepts empty or https links only', () {
      expect(Validators.optionalHttpsUrl(''), isNull);
      expect(Validators.optionalHttpsUrl('https://example.com/a.png'), isNull);
      expect(Validators.optionalHttpsUrl('http://example.com/a.png'), isNotNull);
      expect(Validators.optionalHttpsUrl('not a url'), isNotNull);
      expect(Validators.optionalHttpsUrl('https://'), isNotNull);
    });
  });

  group('AppUser', () {
    test('shownName falls back to the email prefix', () {
      expect(
        const AppUser(uid: '1', displayName: ' Yulia ').shownName,
        'Yulia',
      );
      expect(
        const AppUser(uid: '1', email: 'john.doe@example.com').shownName,
        'john.doe',
      );
      expect(const AppUser(uid: '1').shownName, 'User');
    });

    test('provider helpers', () {
      const user = AppUser(uid: '1', providerIds: ['password', 'google.com']);
      expect(user.hasPassword, isTrue);
      expect(user.hasGoogle, isTrue);
    });
  });
}
