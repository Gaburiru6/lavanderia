import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/auth.dart';
import '../models/customer.dart';
import '../models/dashboard.dart';
import '../models/garment_type.dart';
import '../models/order.dart';
import 'settings_storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  const ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class HealthCheckResult {
  final String status;
  final String appName;
  final String version;
  final String database;
  final int latencyMs;

  const HealthCheckResult({
    required this.status,
    required this.appName,
    required this.version,
    required this.database,
    required this.latencyMs,
  });
}

class ApiClient {
  final http.Client _httpClient;
  String _baseUrl;
  String? _accessToken;
  String? _refreshToken;
  Future<bool>? _refreshFuture;

  void Function(AuthSession session)? onSessionRefreshed;
  void Function()? onUnauthorized;

  ApiClient({
    required String baseUrl,
    http.Client? httpClient,
    this._accessToken,
    this._refreshToken,
  })  : _baseUrl = SettingsStorage.normalizeBaseUrl(baseUrl),
        _httpClient = httpClient ?? http.Client();

  String get baseUrl => _baseUrl;
  bool get hasToken => _accessToken != null && _accessToken!.isNotEmpty;

  void updateBaseUrl(String newBaseUrl) {
    _baseUrl = SettingsStorage.normalizeBaseUrl(newBaseUrl);
  }

  void setTokens({required String accessToken, required String refreshToken}) {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  void clearTokens() {
    _accessToken = null;
    _refreshToken = null;
  }

  Uri _uri(String path, [Map<String, String>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$cleanPath');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? body,
    String? overrideBaseUrl,
    bool requiresAuth = true,
    bool allowRefreshRetry = true,
  }) async {
    final targetUri = overrideBaseUrl != null
        ? Uri.parse('${SettingsStorage.normalizeBaseUrl(overrideBaseUrl)}$path')
        : _uri(path, queryParams);

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (requiresAuth && _accessToken != null && _accessToken!.isNotEmpty)
        'Authorization': 'Bearer $_accessToken',
    };

    try {
      final response = await _sendHttp(method, targetUri, headers, body);
      final rawBody = utf8.decode(response.bodyBytes);
      dynamic decoded;
      if (rawBody.isNotEmpty) {
        decoded = jsonDecode(rawBody);
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      if (response.statusCode == 401 && requiresAuth) {
        if (allowRefreshRetry && _refreshToken != null && _refreshToken!.isNotEmpty) {
          final refreshed = await _attemptRefresh();
          if (refreshed) {
            return await _request(
              method,
              path,
              queryParams: queryParams,
              body: body,
              overrideBaseUrl: overrideBaseUrl,
              requiresAuth: requiresAuth,
              allowRefreshRetry: false,
            );
          }
        }
        clearTokens();
        onUnauthorized?.call();
      }

      throw ApiException(
        _extractErrorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Tempo esgotado ao conectar com a API. Verifique a URL e se o servidor está ativo.',
        isNetworkError: true,
      );
    } catch (_) {
      throw ApiException(
        'Não foi possível conectar à API ($_baseUrl). Verifique a URL em Configurações.',
        isNetworkError: true,
      );
    }
  }

  Future<http.Response> _sendHttp(
    String method,
    Uri targetUri,
    Map<String, String> headers,
    Map<String, dynamic>? body,
  ) {
    const timeout = Duration(seconds: 12);
    switch (method) {
      case 'GET':
        return _httpClient.get(targetUri, headers: headers).timeout(timeout);
      case 'POST':
        return _httpClient
            .post(targetUri, headers: headers, body: jsonEncode(body))
            .timeout(timeout);
      case 'PUT':
        return _httpClient
            .put(targetUri, headers: headers, body: jsonEncode(body))
            .timeout(timeout);
      case 'PATCH':
        return _httpClient
            .patch(targetUri, headers: headers, body: jsonEncode(body))
            .timeout(timeout);
      case 'DELETE':
        return _httpClient.delete(targetUri, headers: headers).timeout(timeout);
      default:
        throw ApiException('Método HTTP não suportado: $method');
    }
  }

  Future<bool> _attemptRefresh() async {
    if (_refreshFuture != null) {
      return _refreshFuture!;
    }
    final refreshTok = _refreshToken;
    if (refreshTok == null || refreshTok.isEmpty) {
      return false;
    }

    final future = () async {
      try {
        final json = await _request(
          'POST',
          '/api/v1/auth/refresh',
          body: {'refresh_token': refreshTok},
          requiresAuth: false,
          allowRefreshRetry: false,
        ) as Map<String, dynamic>;
        final session = AuthSession.fromJson(json);
        setTokens(accessToken: session.accessToken, refreshToken: session.refreshToken);
        onSessionRefreshed?.call(session);
        return true;
      } catch (_) {
        return false;
      } finally {
        _refreshFuture = null;
      }
    }();

    _refreshFuture = future;
    return future;
  }

  static String _extractErrorMessage(dynamic decoded, int statusCode) {
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is Map<String, dynamic> && detail['message'] != null) {
        return detail['message'].toString();
      }
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] != null) {
          return first['msg'].toString();
        }
      }
      if (decoded['message'] != null) {
        return decoded['message'].toString();
      }
    }
    return 'Erro na requisição (HTTP $statusCode).';
  }

  Future<HealthCheckResult> testConnection({String? overrideBaseUrl}) async {
    final watch = Stopwatch()..start();
    final json = await _request(
      'GET',
      '/health',
      overrideBaseUrl: overrideBaseUrl,
      requiresAuth: false,
      allowRefreshRetry: false,
    ) as Map<String, dynamic>;
    watch.stop();
    return HealthCheckResult(
      status: json['status'] as String? ?? 'ok',
      appName: json['app_name'] as String? ?? 'Lavanderia API',
      version: json['version'] as String? ?? '1.1.0',
      database: json['database'] as String? ?? 'connected',
      latencyMs: watch.elapsedMilliseconds,
    );
  }

  // Auth & Users
  Future<AuthStatus> getAuthStatus() async {
    final json = await _request(
      'GET',
      '/api/v1/auth/status',
      requiresAuth: false,
      allowRefreshRetry: false,
    ) as Map<String, dynamic>;
    return AuthStatus.fromJson(json);
  }

  Future<AuthSession> setupAdmin({
    required String name,
    required String username,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/api/v1/auth/setup',
      body: {'name': name, 'username': username, 'password': password},
      requiresAuth: false,
      allowRefreshRetry: false,
    ) as Map<String, dynamic>;
    return AuthSession.fromJson(json);
  }

  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/api/v1/auth/login',
      body: {'username': username, 'password': password},
      requiresAuth: false,
      allowRefreshRetry: false,
    ) as Map<String, dynamic>;
    return AuthSession.fromJson(json);
  }

  Future<AuthUser> getMe() async {
    final json = await _request('GET', '/api/v1/auth/me') as Map<String, dynamic>;
    return AuthUser.fromJson(json);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _request(
      'POST',
      '/api/v1/auth/change-password',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }

  Future<List<AuthUser>> getUsers() async {
    final list = await _request('GET', '/api/v1/auth/users') as List<dynamic>;
    return list.map((e) => AuthUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AuthUser> createUser({
    required String name,
    required String username,
    required String password,
    String role = 'operator',
  }) async {
    final json = await _request(
      'POST',
      '/api/v1/auth/users',
      body: {
        'name': name,
        'username': username,
        'password': password,
        'role': role,
      },
    ) as Map<String, dynamic>;
    return AuthUser.fromJson(json);
  }

  Future<AuthUser> updateUser(
    int userId, {
    String? name,
    String? role,
    bool? isActive,
    String? newPassword,
  }) async {
    final body = <String, dynamic>{
      'name': ?name,
      'role': ?role,
      'is_active': ?isActive,
      'new_password': ?newPassword,
    };
    final json = await _request(
      'PATCH',
      '/api/v1/auth/users/$userId',
      body: body,
    ) as Map<String, dynamic>;
    return AuthUser.fromJson(json);
  }

  Future<void> deleteUser(int userId) async {
    await _request('DELETE', '/api/v1/auth/users/$userId');
  }

  // Customers
  Future<List<Customer>> getCustomers({String? search}) async {
    final params = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    final list = await _request('GET', '/api/v1/customers', queryParams: params) as List<dynamic>;
    return list.map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Customer> createCustomer({
    required String name,
    required String phone,
    String? email,
    String? address,
    String? notes,
  }) async {
    final json = await _request(
      'POST',
      '/api/v1/customers',
      body: {
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'notes': notes,
      },
    ) as Map<String, dynamic>;
    return Customer.fromJson(json);
  }

  Future<Customer> updateCustomer(
    int id, {
    required String name,
    required String phone,
    String? email,
    String? address,
    String? notes,
  }) async {
    final json = await _request(
      'PUT',
      '/api/v1/customers/$id',
      body: {
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'notes': notes,
      },
    ) as Map<String, dynamic>;
    return Customer.fromJson(json);
  }

  Future<void> deleteCustomer(int id) async {
    await _request('DELETE', '/api/v1/customers/$id');
  }

  // Garments
  Future<List<GarmentType>> getGarments({String? search, String? category}) async {
    final params = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty && category != 'Todas') {
      params['category'] = category.trim();
    }
    final list = await _request('GET', '/api/v1/garments', queryParams: params) as List<dynamic>;
    return list.map((e) => GarmentType.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GarmentType> createGarment({
    required String name,
    required double unitPrice,
    required String category,
    required String iconKey,
  }) async {
    final json = await _request(
      'POST',
      '/api/v1/garments',
      body: {
        'name': name,
        'unit_price': unitPrice,
        'category': category,
        'icon_key': iconKey,
      },
    ) as Map<String, dynamic>;
    return GarmentType.fromJson(json);
  }

  Future<GarmentType> updateGarment(
    int id, {
    required String name,
    required double unitPrice,
    required String category,
    required String iconKey,
  }) async {
    final json = await _request(
      'PUT',
      '/api/v1/garments/$id',
      body: {
        'name': name,
        'unit_price': unitPrice,
        'category': category,
        'icon_key': iconKey,
      },
    ) as Map<String, dynamic>;
    return GarmentType.fromJson(json);
  }

  Future<void> deleteGarment(int id) async {
    await _request('DELETE', '/api/v1/garments/$id');
  }

  // Orders
  Future<List<OrderSummary>> getOrders({
    int? customerId,
    String? status,
    String? paymentStatus,
  }) async {
    final params = <String, String>{};
    if (customerId != null) params['customer_id'] = customerId.toString();
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (paymentStatus != null && paymentStatus.isNotEmpty) {
      params['payment_status'] = paymentStatus;
    }
    final list = await _request('GET', '/api/v1/orders', queryParams: params) as List<dynamic>;
    return list.map((e) => OrderSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<OrderDetail> getOrderDetail(int orderId) async {
    final json = await _request('GET', '/api/v1/orders/$orderId') as Map<String, dynamic>;
    return OrderDetail.fromJson(json);
  }

  Future<OrderDetail> createOrder({
    required int customerId,
    required List<Map<String, int>> items,
    double discount = 0.0,
    String paymentStatus = 'unpaid',
    String? notes,
  }) async {
    final json = await _request(
      'POST',
      '/api/v1/orders',
      body: {
        'customer_id': customerId,
        'items': items,
        'discount': discount,
        'payment_status': paymentStatus,
        'notes': notes,
      },
    ) as Map<String, dynamic>;
    return OrderDetail.fromJson(json);
  }

  Future<OrderDetail> updateOrder(
    int orderId, {
    String? status,
    String? paymentStatus,
    bool markWhatsappShared = false,
  }) async {
    final body = <String, dynamic>{
      'status': ?status,
      'payment_status': ?paymentStatus,
      if (markWhatsappShared) 'mark_whatsapp_shared': true,
    };
    final json = await _request('PATCH', '/api/v1/orders/$orderId', body: body) as Map<String, dynamic>;
    return OrderDetail.fromJson(json);
  }

  Future<void> deleteOrder(int orderId) async {
    await _request('DELETE', '/api/v1/orders/$orderId');
  }

  // Dashboard
  Future<DashboardData> getDashboard({String period = '30d'}) async {
    final json = await _request(
      'GET',
      '/api/v1/dashboard',
      queryParams: {'period': period},
    ) as Map<String, dynamic>;
    return DashboardData.fromJson(json);
  }
}
