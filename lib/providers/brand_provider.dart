import 'package:flutter/foundation.dart' hide Brand;
import 'package:retail_customer/models/brand.dart';
import 'package:retail_customer/services/api_service.dart';

class BrandProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<Brand> _brands = [];
  bool loading = false;
  String? error;
  int _requestId = 0;

  List<Brand> get brands => _brands;

  Future<void> fetchBrands({String? search}) async {
    final q = (search ?? '').trim();
    final id = ++_requestId;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _api.getBrands(page: 1, limit: 50, search: q.isEmpty ? null : q);
      if (id != _requestId) return;
      final data = res.data;
      final body = data is Map && data['body'] != null ? data['body'] : data;
      List<dynamic> list = [];
      if (body is List) {
        list = body;
      } else if (body is Map) {
        final cand = body['brands'] ??
            body['data'] ??
            body['items'] ??
            body['results'] ??
            body['brand'] ??
            body['brandsList'];
        if (cand is List) {
          list = cand;
        } else if (body['pagination'] != null && body['data'] is List) {
          list = body['data'] as List;
        }
      }
      _brands = list
          .whereType<Map>()
          .map((e) => Brand.fromJson(Map<String, dynamic>.from(e)))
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
