import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_constants.dart';
import '../models/auth.dart';

class SettingsStorage {
  final SharedPreferences _prefs;

  SettingsStorage(this._prefs);

  static String normalizeBaseUrl(String rawUrl) {
    var url = rawUrl.trim();
    if (url.isEmpty) return AppConstants.defaultApiUrl;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  String loadApiUrl() {
    final stored = _prefs.getString(AppConstants.apiUrlStorageKey);
    if (stored == null || stored.trim().isEmpty) {
      return AppConstants.defaultApiUrl;
    }
    return normalizeBaseUrl(stored);
  }

  Future<void> saveApiUrl(String url) async {
    await _prefs.setString(AppConstants.apiUrlStorageKey, normalizeBaseUrl(url));
  }

  String loadLaundryName() {
    final stored = _prefs.getString(AppConstants.laundryNameStorageKey);
    if (stored == null || stored.trim().isEmpty) {
      return AppConstants.defaultLaundryName;
    }
    return stored.trim();
  }

  Future<void> saveLaundryName(String name) async {
    final cleaned = name.trim().isEmpty ? AppConstants.defaultLaundryName : name.trim();
    await _prefs.setString(AppConstants.laundryNameStorageKey, cleaned);
  }

  String? loadAccessToken() => _prefs.getString(AppConstants.accessTokenStorageKey);

  String? loadRefreshToken() => _prefs.getString(AppConstants.refreshTokenStorageKey);

  AuthUser? loadUser() {
    final raw = _prefs.getString(AppConstants.userJsonStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(AuthSession session) async {
    await _prefs.setString(AppConstants.accessTokenStorageKey, session.accessToken);
    await _prefs.setString(AppConstants.refreshTokenStorageKey, session.refreshToken);
    await _prefs.setString(AppConstants.userJsonStorageKey, jsonEncode(session.user.toJson()));
  }

  Future<void> saveUser(AuthUser user) async {
    await _prefs.setString(AppConstants.userJsonStorageKey, jsonEncode(user.toJson()));
  }

  Future<void> clearSession() async {
    await _prefs.remove(AppConstants.accessTokenStorageKey);
    await _prefs.remove(AppConstants.refreshTokenStorageKey);
    await _prefs.remove(AppConstants.userJsonStorageKey);
  }
}
