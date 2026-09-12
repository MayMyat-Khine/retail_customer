import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:retail_customer/models/product.dart';
import 'package:retail_customer/services/api_service.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProductProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<Product> _products = [];
  bool loading = false;
  String? error;
  String searchQuery = '';
  bool offline = false;
  int _fetchRequestId = 0;
  static const int _pageSize = 20;
  int _page = 1;
  int _total = 0;
  String _activeBranchId = AppConstants.onlineBranchId;
  String? _activeCategoryId;
  String? _activeBrandId;
  bool loadingMore = false;

  String? get activeCategoryId => _activeCategoryId;
  String? get activeBrandId => _activeBrandId;

  List<Product> get products => _products;
  int get page => _page;
  int get total => _total;

  /// True while more items exist on the server than currently loaded.
  bool get hasMore => _products.length < _total;

  void setSearch(String q) {
    searchQuery = q;
    notifyListeners();
  }

  /// Pulls the product list out of a response, mirroring the admin app's
  /// fetchProducts (products / data / items / results / product / bare list).
  List<dynamic> _extractList(dynamic body) {
    if (body is List) return body;
    if (body is Map) {
      final list = body['products'] ??
          body['data'] ??
          body['items'] ??
          body['results'] ??
          body['product'];
      if (list is List) return list;
    }
    return const [];
  }

  /// Reads page/total from the response to drive scrolling, matching the
  /// admin app: total comes from `res.data['pagination']['total']`
  /// (falls back to `body['total']` / `body['pagination']`), and
  /// `hasMore = products.length < total`.
  void _applyPagination(
    dynamic data,
    dynamic body, {
    required int requestedPage,
  }) {
    int? total;
    int? page;

    final pagination = data is Map
        ? (data['pagination'] ?? (body is Map ? body['pagination'] : null))
        : null;
    if (pagination is Map) {
      total = pagination['total'] is num
          ? (pagination['total'] as num).toInt()
          : total;
      page = pagination['page'] is num
          ? (pagination['page'] as num).toInt()
          : page;
    }
    if (body is Map) {
      total ??= body['total'] is num ? (body['total'] as num).toInt() : null;
      page ??= body['page'] is num ? (body['page'] as num).toInt() : null;
    }

    _total = total ?? _products.length;
    _page = page ?? requestedPage;
  }

  Future<void> _cache(List<Product> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.cachedProductsKey,
      jsonEncode(list.map((e) => e.toCacheJson()).toList()),
    );
  }

  Future<void> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.cachedProductsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List;
      _products = list
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      offline = true;
    } catch (_) {}
  }

  /// Single entry point for product listing: the first load (use
  /// [search]/[branchId]/[categoryId], [loadMore] = false) and pagination on scroll
  /// ([loadMore] = true). When [loadMore] is true it appends page `_page + 1`.
  /// A new search always restarts at page 1. `hasMore` is derived from
  /// `pagination.total` in the response.
  Future<void> fetchProducts({
    String? search,
    String? branchId,
    String? categoryId,
    String? brandId,
    int page = 1,
    int limit = _pageSize,
    bool loadMore = false,
  }) async {
    String effectiveQuery;
    String effectiveBranch;
    String? effectiveCategory;
    String? effectiveBrand;
    if (loadMore) {
      effectiveBranch = _activeBranchId;
      effectiveCategory = _activeCategoryId;
      effectiveBrand = _activeBrandId;
      effectiveQuery = searchQuery;
    } else {
      if (branchId != null) _activeBranchId = branchId;
      effectiveBranch = _activeBranchId;
      _activeCategoryId = categoryId;
      effectiveCategory = _activeCategoryId;
      _activeBrandId = brandId;
      effectiveBrand = _activeBrandId;
      effectiveQuery = search ?? ""; //(search ?? searchQuery).trim();
      searchQuery = effectiveQuery;
    }
    final nextPage = loadMore ? _page + 1 : page;
    final requestId = ++_fetchRequestId;
    loading = true;
    if (loadMore) loadingMore = true;
    error = null;
    offline = false;
    if (!loadMore) _total = 0;
    notifyListeners();
    try {
      final res = await _api.getProductsByBranch(
        effectiveBranch,
        effectiveQuery.isEmpty ? null : effectiveQuery,
        page: nextPage,
        limit: limit,
        categoryId: effectiveCategory,
        brandId: effectiveBrand,
      );
      if (requestId != _fetchRequestId) return;

      final body = res.data['body'] ?? res.data;
      final fetched = _extractList(body)
          .whereType<Map>()
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _products = loadMore ? [..._products, ...fetched] : fetched;
      _applyPagination(res.data, body, requestedPage: nextPage);
      if (effectiveQuery.isEmpty && effectiveCategory == null && effectiveBrand == null) {
        await _cache(_products);
      }
    } catch (e) {
      if (requestId != _fetchRequestId) return;
      error = e.toString();
      if (!loadMore) {
        if (effectiveQuery.isEmpty && effectiveCategory == null && effectiveBrand == null)
          await _loadCache();
        error = _products.isEmpty ? error : 'Showing cached products (offline)';
      }
    } finally {
      if (requestId == _fetchRequestId) {
        loading = false;
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<Product?> getById(String id) async {
    try {
      final res = await _api.getProductById(AppConstants.onlineBranchId, id);
      final body = res.data['body'] ?? res.data;
      if (body is Map<String, dynamic>) return Product.fromJson(body);
    } catch (_) {
      try {
        return _products.firstWhere((p) => p.pathId == id);
      } catch (_) {}
    }
    return null;
  }

  void clearError() {
    error = null;
    notifyListeners();
  }
}
