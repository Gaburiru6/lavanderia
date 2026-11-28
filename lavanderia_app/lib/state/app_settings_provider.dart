import 'package:flutter/foundation.dart';

import '../core/config/app_constants.dart';
import '../services/api_client.dart';
import '../services/settings_storage.dart';

class AppSettingsProvider extends ChangeNotifier {
  final SettingsStorage _storage;
  final ApiClient apiClient;

  String _apiUrl;
  String _laundryName;
  bool _isTesting = false;
  HealthCheckResult? _lastHealth;
  String? _lastConnectionError;

  AppSettingsProvider({
    required SettingsStorage storage,
    required this.apiClient,
  })  : _storage = storage,
        _apiUrl = storage.loadApiUrl(),
        _laundryName = storage.loadLaundryName();

  String get apiUrl => _apiUrl;
  String get laundryName => _laundryName;
  bool get isTesting => _isTesting;
  HealthCheckResult? get lastHealth => _lastHealth;
  String? get lastConnectionError => _lastConnectionError;

  Future<void> saveSettings({
    required String apiUrl,
    required String laundryName,
  }) async {
    final normalized = SettingsStorage.normalizeBaseUrl(apiUrl);
    final cleanedName = laundryName.trim().isEmpty
        ? AppConstants.defaultLaundryName
        : laundryName.trim();

    await _storage.saveApiUrl(normalized);
    await _storage.saveLaundryName(cleanedName);

    _apiUrl = normalized;
    _laundryName = cleanedName;
    apiClient.updateBaseUrl(normalized);
    notifyListeners();
  }

  Future<bool> testConnection([String? candidateUrl]) async {
    _isTesting = true;
    _lastConnectionError = null;
    notifyListeners();

    try {
      final result = await apiClient.testConnection(
        overrideBaseUrl: candidateUrl?.trim().isNotEmpty == true ? candidateUrl : null,
      );
      _lastHealth = result;
      _lastConnectionError = null;
      return true;
    } catch (e) {
      _lastHealth = null;
      _lastConnectionError = e.toString();
      return false;
    } finally {
      _isTesting = false;
      notifyListeners();
    }
  }

  Future<void> resetDefaults() async {
    await saveSettings(
      apiUrl: AppConstants.defaultApiUrl,
      laundryName: AppConstants.defaultLaundryName,
    );
  }
}
