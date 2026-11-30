import 'package:flutter_test/flutter_test.dart';

import 'package:santo_hotel/core/utils/dates.dart';
import 'package:santo_hotel/core/utils/money.dart';
import 'package:santo_hotel/core/utils/validators.dart';

void main() {
  group('Booking utilities', () {
    test('counts nights across a stay', () {
      expect(Dates.nights('2026-12-10', '2026-12-12'), 2);
      expect(Dates.nights('2026-12-10', '2026-12-10'), 0);
      expect(Dates.nights('2026-12-12', '2026-12-10'), 0);
    });

    test('formats naira and the display-only USD conversion', () {
      expect(
        Money.format('144000', currency: 'NGN', display: 'NGN'),
        contains('144,000'),
      );
      expect(
        Money.format('150000', currency: 'NGN', display: 'USD'),
        contains('100'),
      );
    });

    test('validates guest signup rules', () {
      expect(Validators.email('guest@santohotel.test'), isNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.password('abc12345'), isNull);
      expect(Validators.password('password'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
    });
  });
}
