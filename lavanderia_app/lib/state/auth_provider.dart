import 'package:flutter/foundation.dart';

import '../models/auth.dart';
import '../services/api_client.dart';
import '../services/settings_storage.dart';

enum AuthLifecycleState { initializing, unauthenticated, authenticated }

class AuthProvider extends ChangeNotifier {
  final SettingsStorage _storage;
  final ApiClient _api;

  AuthLifecycleState _state = AuthLifecycleState.initializing;
  AuthUser? _currentUser;
  bool _needsSetup = false;
  bool _isSubmitting = false;
  bool _isCheckingServer = false;
  String? _statusError;
  List<AuthUser> _users = [];
  bool _isLoadingUsers = false;

  AuthProvider({
    required this._storage,
    required ApiClient apiClient,
  }) : _api = apiClient {
    _api.onSessionRefreshed = _handleSilentRefresh;
    _api.onUnauthorized = _handleUnauthorized;
  }

  AuthLifecycleState get state => _state;
  AuthUser? get currentUser => _currentUser;
  bool get needsSetup => _needsSetup;
  bool get isSubmitting => _isSubmitting;
  bool get isCheckingServer => _isCheckingServer;
  String? get statusError => _statusError;
  List<AuthUser> get users => _users;
  bool get isLoadingUsers => _isLoadingUsers;
  bool get isAuthenticated => _state == AuthLifecycleState.authenticated;

  Future<void> initialize() async {
    final savedAccess = _storage.loadAccessToken();
    final savedRefresh = _storage.loadRefreshToken();
    final savedUser = _storage.loadUser();

    if (savedAccess != null &&
        savedAccess.isNotEmpty &&
        savedRefresh != null &&
        savedRefresh.isNotEmpty) {
      _api.setTokens(accessToken: savedAccess, refreshToken: savedRefresh);
      _currentUser = savedUser;

      try {
        final freshUser = await _api.getMe();
        _currentUser = freshUser;
        await _storage.saveUser(freshUser);
        _state = AuthLifecycleState.authenticated;
        notifyListeners();
        return;
      } on ApiException catch (e) {
        if (e.isNetworkError && savedUser != null) {
          // Keeps session intact if backend is temporarily offline; UI handles retry/settings.
          _currentUser = savedUser;
          _state = AuthLifecycleState.authenticated;
          notifyListeners();
          return;
        }
        await _clearLocalSession();
      } catch (_) {
        await _clearLocalSession();
      }
    }

    _state = AuthLifecycleState.unauthenticated;
    notifyListeners();
    await checkServerStatus();
  }

  Future<void> checkServerStatus() async {
    _isCheckingServer = true;
    _statusError = null;
    notifyListeners();

    try {
      final status = await _api.getAuthStatus();
      _needsSetup = status.needsSetup;
      _statusError = null;
    } catch (e) {
      _statusError = e.toString();
    } finally {
      _isCheckingServer = false;
      notifyListeners();
    }
  }

  Future<void> setupInitialAdmin({
    required String name,
    required String username,
    required String password,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      final session = await _api.setupAdmin(
        name: name,
        username: username,
        password: password,
      );
      await _applySession(session);
      _needsSetup = false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      final session = await _api.login(username: username, password: password);
      await _applySession(session);
      _needsSetup = false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  Future<void> fetchUsers() async {
    if (_currentUser?.isAdmin != true) return;
    _isLoadingUsers = true;
    notifyListeners();
    try {
      _users = await _api.getUsers();
    } finally {
      _isLoadingUsers = false;
      notifyListeners();
    }
  }

  Future<void> createUser({
    required String name,
    required String username,
    required String password,
    required String role,
  }) async {
    await _api.createUser(
      name: name,
      username: username,
      password: password,
      role: role,
    );
    await fetchUsers();
  }

  Future<void> updateUser(
    int userId, {
    String? name,
    String? role,
    bool? isActive,
    String? newPassword,
  }) async {
    await _api.updateUser(
      userId,
      name: name,
      role: role,
      isActive: isActive,
      newPassword: newPassword,
    );
    await fetchUsers();
  }

  Future<void> deleteUser(int userId) async {
    await _api.deleteUser(userId);
    await fetchUsers();
  }

  Future<void> logout() async {
    await _clearLocalSession();
    _state = AuthLifecycleState.unauthenticated;
    notifyListeners();
    await checkServerStatus();
  }

  Future<void> _applySession(AuthSession session) async {
    _api.setTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    _currentUser = session.user;
    await _storage.saveSession(session);
    _state = AuthLifecycleState.authenticated;
  }

  void _handleSilentRefresh(AuthSession session) {
    _currentUser = session.user;
    _storage.saveSession(session);
    notifyListeners();
  }

  void _handleUnauthorized() {
    if (_state == AuthLifecycleState.unauthenticated) return;
    _clearLocalSession();
    _state = AuthLifecycleState.unauthenticated;
    notifyListeners();
  }

  Future<void> _clearLocalSession() async {
    _api.clearTokens();
    _currentUser = null;
    _users = [];
    await _storage.clearSession();
  }
}
