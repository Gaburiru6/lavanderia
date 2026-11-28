import 'package:flutter/foundation.dart';

import '../models/garment_type.dart';
import '../services/api_client.dart';

class GarmentsProvider extends ChangeNotifier {
  final ApiClient _api;

  GarmentsProvider(this._api);

  List<GarmentType> _garments = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  String _selectedCategory = 'Todas';

  List<GarmentType> get garments => _garments;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  List<String> get availableCategories {
    final set = <String>{'Todas'};
    for (final item in _garments) {
      set.add(item.category);
    }
    return set.toList();
  }

  Future<void> fetchGarments({String? search, String? category}) async {
    if (search != null) _searchQuery = search;
    if (category != null) _selectedCategory = category;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _garments = await _api.getGarments(
        search: _searchQuery,
        category: _selectedCategory == 'Todas' ? null : _selectedCategory,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<GarmentType>> fetchAllActiveDirect() async {
    final list = await _api.getGarments();
    _garments = list;
    notifyListeners();
    return list;
  }

  Future<GarmentType> createGarment({
    required String name,
    required double unitPrice,
    required String category,
    required String iconKey,
  }) async {
    final created = await _api.createGarment(
      name: name,
      unitPrice: unitPrice,
      category: category,
      iconKey: iconKey,
    );
    await fetchGarments();
    return created;
  }

  Future<GarmentType> updateGarment(
    int id, {
    required String name,
    required double unitPrice,
    required String category,
    required String iconKey,
  }) async {
    final updated = await _api.updateGarment(
      id,
      name: name,
      unitPrice: unitPrice,
      category: category,
      iconKey: iconKey,
    );
    await fetchGarments();
    return updated;
  }

  Future<void> deleteGarment(int id) async {
    await _api.deleteGarment(id);
    await fetchGarments();
  }

  void clear() {
    _garments = [];
    _error = null;
    _searchQuery = '';
    _selectedCategory = 'Todas';
    _isLoading = false;
    notifyListeners();
  }
}
