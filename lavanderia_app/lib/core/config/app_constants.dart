import 'package:flutter/foundation.dart';

class AppConstants {
  AppConstants._();

  static const String defaultLaundryName = 'Lavanderia AquaClean';
  static const String apiUrlStorageKey = 'lavanderia_api_base_url';
  static const String laundryNameStorageKey = 'lavanderia_display_name';
  static const String accessTokenStorageKey = 'lavanderia_access_token';
  static const String refreshTokenStorageKey = 'lavanderia_refresh_token';
  static const String userJsonStorageKey = 'lavanderia_auth_user_json';

  static const bool useSameOriginApi = bool.fromEnvironment(
    'USE_SAME_ORIGIN_API',
    defaultValue: false,
  );

  static String get defaultApiUrl {
    if (kIsWeb) {
      if (useSameOriginApi && Uri.base.hasAuthority) {
        return Uri.base.origin;
      }
      final host = Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost';
      final scheme = Uri.base.scheme == 'https' ? 'https' : 'http';
      return '$scheme://$host:8000';
    }
    return 'http://10.0.2.2:8000';
  }
}
