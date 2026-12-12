import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CachedEntry<T> {
  const CachedEntry({required this.data, required this.cachedAt});

  final T data;
  final DateTime cachedAt;
}

class LocalCacheService {
  LocalCacheService(this._prefs);

  final SharedPreferences _prefs;

  static const String _themeModeKey = 'ai_mentor_theme_mode';
  static const String _localeKey = 'ai_mentor_locale_code';
  static const String _prefsSkippedKey = 'ai_mentor_preferences_skipped';
  static const String _surfacedNotifIdsKey = 'ai_mentor_surfaced_notif_ids';
  static const String _cachePrefix = 'ai_mentor_cache_';

  List<String> getSurfacedNotificationIds() =>
      _prefs.getStringList(_surfacedNotifIdsKey) ?? const [];

  Future<void> setSurfacedNotificationIds(List<String> ids) =>
      _prefs.setStringList(_surfacedNotifIdsKey, ids.take(120).toList());

  String? getThemeModeName() => _prefs.getString(_themeModeKey);

  Future<void> setThemeModeName(String mode) =>
      _prefs.setString(_themeModeKey, mode);

  String? getLocaleCode() => _prefs.getString(_localeKey);

  Future<void> setLocaleCode(String code) =>
      _prefs.setString(_localeKey, code);

  bool getPreferencesSkipped() => _prefs.getBool(_prefsSkippedKey) ?? false;

  Future<void> setPreferencesSkipped(bool skipped) =>
      _prefs.setBool(_prefsSkippedKey, skipped);

  Future<void> saveJson(String key, Object value) async {
    final envelope = {
      'cachedAt': DateTime.now().toUtc().toIso8601String(),
      'data': value,
    };
    await _prefs.setString('$_cachePrefix$key', jsonEncode(envelope));
  }

  CachedEntry<dynamic>? readJson(String key) {
    final raw = _prefs.getString('$_cachePrefix$key');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final cachedAt = DateTime.tryParse(decoded['cachedAt'] as String? ?? '');
      if (cachedAt == null) return null;
      return CachedEntry<dynamic>(
        data: decoded['data'],
        cachedAt: cachedAt,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> removeCache(String key) => _prefs.remove('$_cachePrefix$key');

  Future<void> clearUserCaches() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_cachePrefix));
    for (final key in keys.toList()) {
      await _prefs.remove(key);
    }
    await _prefs.remove(_prefsSkippedKey);
  }
}
