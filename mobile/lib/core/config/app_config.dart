import 'package:flutter/foundation.dart';

import 'content.dart';

/// Compile-time defaults. Override at build time:
///
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000
///   flutter build apk --dart-define=API_BASE_URL=https://your-domain.com
///
/// The emulator reaches the host machine through 10.0.2.2, so that is the safe
/// development default. Guests can also change the server address at runtime
/// from Profile → Connection.
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static const String hotelSlug = String.fromEnvironment('HOTEL_SLUG');

  static const String appName = AppContent.brandName;
  static const String packageId = 'com.santohotel.santo_hotel';
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static bool get isDebug => kDebugMode;

  /// Normalises a user-entered server address (`192.168.1.20:3000` → URL).
  static String normaliseBaseUrl(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return apiBaseUrl;
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'http://$value';
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }
}
