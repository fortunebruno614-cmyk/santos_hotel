import 'package:shared_preferences/shared_preferences.dart';

/// Non-sensitive preferences only. Session cookies live in encrypted storage.
class Preferences {
  Preferences(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'santo.themeMode';
  static const _currencyKey = 'santo.displayCurrency';
  static const _baseUrlKey = 'santo.baseUrl';
  static const _recentSearchesKey = 'santo.recentSearches';

  static Future<Preferences> load() async =>
      Preferences(await SharedPreferences.getInstance());

  String? get baseUrl => _prefs.getString(_baseUrlKey);
  Future<void> setBaseUrl(String? value) async {
    if (value == null || value.isEmpty) {
      await _prefs.remove(_baseUrlKey);
    } else {
      await _prefs.setString(_baseUrlKey, value);
    }
  }

  String get themeMode => _prefs.getString(_themeKey) ?? 'system';
  Future<void> setThemeMode(String value) => _prefs.setString(_themeKey, value);

  String get displayCurrency => _prefs.getString(_currencyKey) ?? 'NGN';
  Future<void> setDisplayCurrency(String value) =>
      _prefs.setString(_currencyKey, value);

  List<String> get recentSearches =>
      _prefs.getStringList(_recentSearchesKey) ?? const [];

  Future<void> addRecentSearch(String value) async {
    final list = [...recentSearches];
    list.remove(value);
    list.insert(0, value);
    await _prefs.setStringList(_recentSearchesKey, list.take(5).toList());
  }
}
