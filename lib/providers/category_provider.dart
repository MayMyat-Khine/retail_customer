import 'package:flutter/foundation.dart' hide Category;
import 'package:retail_customer/models/category.dart';
import 'package:retail_customer/services/api_service.dart';

class CategoryProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<Category> _categories = [];
  bool loading = false;
  String? error;
  int _requestId = 0;
  String _lastSearch = '';

  List<Category> get categories => _categories;

  Future<void> fetchCategories({String? search}) async {
    final q = (search ?? '').trim();
    _lastSearch = q;
    final id = ++_requestId;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _api.getCategories(
          page: 1, limit: 50, search: q.isEmpty ? null : q);
      if (id != _requestId) return;
      final data = res.data;
      final body = data is Map && data['body'] != null ? data['body'] : data;
      List<dynamic> list = [];
      if (body is List) {
        list = body;
      } else if (body is Map) {
        final cand = body['categories'] ??
            body['data'] ??
            body['items'] ??
            body['results'] ??
            body['category'] ??
            body['categoriesList'];
        if (cand is List) {
          list = cand;
        } else if (body['pagination'] != null && body['data'] is List) {
          list = body['data'] as List;
        }
      }
      _categories = list
          .whereType<Map>()
          .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      if (id != _requestId) return;
      error = e.toString();
    }
    if (id == _requestId) {
      loading = false;
      notifyListeners();
    }
  }

  void clearError() {
    error = null;
    notifyListeners();
  }
}
