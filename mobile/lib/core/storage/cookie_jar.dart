import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A small cookie record persisted in Android's encrypted storage.
///
/// The website issues an httpOnly JWT session cookie. Native HTTP clients do not
/// share a browser cookie jar, so we mirror the RFC 6265 basics ourselves:
/// store the raw value, send it back as a `Cookie` header, and expire it when
/// the server says so. Persisting it in secure storage — never in plain
/// SharedPreferences — keeps the session token encrypted at rest.
class StoredCookie {
  const StoredCookie({
    required this.name,
    required this.value,
    required this.domain,
    this.path = '/',
    this.expiresAt,
  });

  final String name;
  final String value;
  final String domain;
  final String path;
  final DateTime? expiresAt;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now().toUtc());

  Map<String, dynamic> toJson() => {
    'name': name,
    'value': value,
    'domain': domain,
    'path': path,
    'expiresAt': expiresAt?.toIso8601String(),
  };

  factory StoredCookie.fromJson(Map<String, dynamic> json) => StoredCookie(
    name: json['name'] as String? ?? '',
    value: json['value'] as String? ?? '',
    domain: json['domain'] as String? ?? '',
    path: json['path'] as String? ?? '/',
    expiresAt: json['expiresAt'] == null
        ? null
        : DateTime.tryParse(json['expiresAt'] as String),
  );
}

class CookieJar {
  CookieJar({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'santo.cookies.v1';
  final FlutterSecureStorage _storage;
  List<StoredCookie>? _cache;

  Future<List<StoredCookie>> _load() async {
    if (_cache != null) return _cache!;
    final raw = await _storage.read(key: _key);
    final list = <StoredCookie>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            list.add(StoredCookie.fromJson(item));
          }
        }
      } catch (_) {
        // Corrupt storage must never brick the app; start a clean jar.
      }
    }
    _cache = list.where((cookie) => !cookie.isExpired).toList();
    return _cache!;
  }

  Future<void> _persist() async {
    await _storage.write(
      key: _key,
      value: jsonEncode((_cache ?? const []).map((c) => c.toJson()).toList()),
    );
  }

  Future<List<StoredCookie>> cookiesFor(Uri uri) async {
    final cookies = await _load();
    final domain = uri.host;
    return cookies.where((cookie) {
      if (cookie.isExpired) return false;
      final cookieDomain = cookie.domain.replaceFirst(RegExp(r'^\.'), '');
      return domain == cookieDomain || domain.endsWith('.$cookieDomain');
    }).toList();
  }

  Future<String?> headerFor(Uri uri) async {
    final matches = await cookiesFor(uri);
    if (matches.isEmpty) return null;
    return matches.map((cookie) => '${cookie.name}=${cookie.value}').join('; ');
  }

  Future<void> saveFromResponse(Uri uri, List<String> setCookieHeaders) async {
    if (setCookieHeaders.isEmpty) return;
    final cookies = await _load();
    for (final header in setCookieHeaders) {
      final parsed = _parse(header, uri);
      if (parsed == null) continue;
      cookies.removeWhere(
        (existing) =>
            existing.name == parsed.name && existing.domain == parsed.domain,
      );
      if (parsed.value.isEmpty || parsed.isExpired) continue;
      cookies.add(parsed);
    }
    _cache = cookies;
    await _persist();
  }

  Future<void> clear() async {
    _cache = [];
    await _storage.delete(key: _key);
  }

  StoredCookie? _parse(String header, Uri uri) {
    final parts = header.split(';').map((part) => part.trim()).toList();
    if (parts.isEmpty) return null;
    final pair = parts.first;
    final separator = pair.indexOf('=');
    if (separator <= 0) return null;
    final name = pair.substring(0, separator).trim();
    final value = pair.substring(separator + 1).trim();

    var domain = uri.host;
    var path = '/';
    DateTime? expiresAt;

    for (final attribute in parts.skip(1)) {
      final index = attribute.indexOf('=');
      final key = (index == -1 ? attribute : attribute.substring(0, index))
          .trim()
          .toLowerCase();
      final attributeValue = index == -1
          ? ''
          : attribute.substring(index + 1).trim();
      if (key == 'domain' && attributeValue.isNotEmpty) {
        domain = attributeValue;
      } else if (key == 'path' && attributeValue.isNotEmpty) {
        path = attributeValue;
      } else if (key == 'max-age') {
        final seconds = int.tryParse(attributeValue);
        if (seconds != null) {
          expiresAt = DateTime.now().toUtc().add(Duration(seconds: seconds));
        }
      } else if (key == 'expires' && expiresAt == null) {
        expiresAt = _parseHttpDate(attributeValue)?.toUtc();
      }
    }

    return StoredCookie(
      name: name,
      value: value,
      domain: domain,
      path: path,
      expiresAt: expiresAt,
    );
  }

  DateTime? _parseHttpDate(String value) {
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    // RFC 1123: Wed, 21 Oct 2015 07:28:00 GMT
    final match = RegExp(
      r'(\d{1,2})[ -]([A-Za-z]{3})[ -](\d{4})[ T](\d{2}):(\d{2}):(\d{2})',
    ).firstMatch(value);
    if (match == null) return null;
    final day = int.tryParse(match.group(1)!);
    final month = months[match.group(2)!.toLowerCase()];
    final year = int.tryParse(match.group(3)!);
    if (day == null || month == null || year == null) return null;
    return DateTime.utc(
      year,
      month,
      day,
      int.tryParse(match.group(4)!) ?? 0,
      int.tryParse(match.group(5)!) ?? 0,
      int.tryParse(match.group(6)!) ?? 0,
    );
  }
}
