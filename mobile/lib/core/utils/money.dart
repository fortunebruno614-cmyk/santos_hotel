import 'package:intl/intl.dart';

/// Display-only currency conversion, mirroring the website's 1,500 NGN/USD
/// display rate. Amounts are always stored and charged in the hotel currency.
class Money {
  const Money._();

  static const double ngnPerUsd = 1500;

  static String format(
    String? amount, {
    String currency = 'NGN',
    String display = 'NGN',
    bool compact = false,
  }) {
    final value = double.tryParse(amount ?? '') ?? 0;
    final base = currency.toUpperCase();
    var target = display.toUpperCase();
    if (target != 'NGN' && target != 'USD') target = base;
    if (target != 'NGN' && target != 'USD') target = base;

    var converted = value;
    if (base == 'NGN' && target == 'USD') converted = value / ngnPerUsd;
    if (base == 'USD' && target == 'NGN') converted = value * ngnPerUsd;

    final symbol = target == 'USD' ? r'$' : '₦';
    final format = compact && converted >= 1000000
        ? NumberFormat.compactCurrency(
            locale: 'en',
            symbol: symbol,
            decimalDigits: 1,
          )
        : NumberFormat.currency(
            locale: target == 'USD' ? 'en_US' : 'en_NG',
            symbol: symbol,
            decimalDigits: converted % 1 == 0 ? 0 : 2,
          );
    return format.format(converted);
  }

  static String plain(String? amount, {String currency = 'NGN'}) {
    final value = double.tryParse(amount ?? '') ?? 0;
    final symbol = currency.toUpperCase() == 'USD' ? r'$' : '₦';
    return '$symbol${NumberFormat('#,##0.##').format(value)}';
  }
}
