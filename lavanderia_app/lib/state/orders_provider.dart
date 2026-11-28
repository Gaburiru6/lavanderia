import 'package:flutter/foundation.dart';

import '../models/order.dart';
import '../services/api_client.dart';

class OrdersProvider extends ChangeNotifier {
  final ApiClient _api;

  OrdersProvider(this._api);

  List<OrderSummary> _orders = [];
  bool _isLoading = false;
  String? _error;

  List<OrderSummary> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchOrders({String? status, String? paymentStatus}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _orders = await _api.getOrders(
        status: status,
        paymentStatus: paymentStatus,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<OrderDetail> getOrderDetail(int orderId) async {
    return _api.getOrderDetail(orderId);
  }

  Future<OrderDetail> createOrder({
    required int customerId,
    required List<Map<String, int>> items,
    double discount = 0.0,
    String paymentStatus = 'unpaid',
    String? notes,
  }) async {
    final created = await _api.createOrder(
      customerId: customerId,
      items: items,
      discount: discount,
      paymentStatus: paymentStatus,
      notes: notes,
    );
    await fetchOrders();
    return created;
  }

  Future<OrderDetail> updateOrder(
    int orderId, {
    String? status,
    String? paymentStatus,
    bool markWhatsappShared = false,
  }) async {
    final updated = await _api.updateOrder(
      orderId,
      status: status,
      paymentStatus: paymentStatus,
      markWhatsappShared: markWhatsappShared,
    );
    await fetchOrders();
    return updated;
  }

  Future<void> deleteOrder(int orderId) async {
    await _api.deleteOrder(orderId);
    await fetchOrders();
  }

  void clear() {
    _orders = [];
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
