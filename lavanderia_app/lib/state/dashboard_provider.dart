import 'package:flutter/foundation.dart';

import '../models/dashboard.dart';
import '../services/api_client.dart';

class DashboardProvider extends ChangeNotifier {
  final ApiClient _api;

  DashboardProvider(this._api);

  DashboardData? _data;
  String _period = '30d';
  bool _isLoading = false;
  String? _error;

  DashboardData? get data => _data;
  String get period => _period;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchDashboard({String? period}) async {
    if (period != null) {
      _period = period;
    }
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _data = await _api.getDashboard(period: _period);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _data = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
