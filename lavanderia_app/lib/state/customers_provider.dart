import 'package:flutter/foundation.dart';

import '../models/customer.dart';
import '../services/api_client.dart';

class CustomersProvider extends ChangeNotifier {
  final ApiClient _api;

  CustomersProvider(this._api);

  List<Customer> _customers = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';

  List<Customer> get customers => _customers;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;

  Future<void> fetchCustomers({String? search}) async {
    if (search != null) {
      _searchQuery = search;
    }
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _customers = await _api.getCustomers(search: _searchQuery);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Customer> createCustomer({
    required String name,
    required String phone,
    String? email,
    String? address,
    String? notes,
  }) async {
    final created = await _api.createCustomer(
      name: name,
      phone: phone,
      email: email,
      address: address,
      notes: notes,
    );
    await fetchCustomers();
    return created;
  }

  Future<Customer> updateCustomer(
    int id, {
    required String name,
    required String phone,
    String? email,
    String? address,
    String? notes,
  }) async {
    final updated = await _api.updateCustomer(
      id,
      name: name,
      phone: phone,
      email: email,
      address: address,
      notes: notes,
    );
    await fetchCustomers();
    return updated;
  }

  Future<void> deleteCustomer(int id) async {
    await _api.deleteCustomer(id);
    await fetchCustomers();
  }

  void clear() {
    _customers = [];
    _error = null;
    _searchQuery = '';
    _isLoading = false;
    notifyListeners();
  }
}
