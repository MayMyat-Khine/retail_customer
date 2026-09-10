import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:retail_customer/models/order.dart';
import 'package:retail_customer/services/api_service.dart';

class OrderProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<CustomerOrder> orders = [];
  bool loading = false;
  bool loadingMore = false;
  String? error;
  CustomerOrder? lastCreated;

  int _page = 1;
  int _total = 0;
  int _fetchRequestId = 0;
  String? _search;
  String? _status;
  String? _branchId;

  bool get hasMore => orders.length < _total;
  int get total => _total;

  Future<void> fetch({
    int page = 1,
    String? branchId,
    String? search,
    String? status,
    bool loadMore = false,
  }) async {
    if (loadMore) {
      if (!hasMore || loading || loadingMore) return;
    } else {
      _search = search;
      _status = status;
      _branchId = branchId;
      _total = 0;
    }
    final nextPage = loadMore ? _page + 1 : page;
    final requestId = ++_fetchRequestId;
    loading = true;
    if (loadMore) loadingMore = true;
    error = null;
    notifyListeners();
    try {
      final res = await _api.getOrders(
        page: nextPage,
        branchId: _branchId,
        search: _search,
        status: _status,
      );
      if (requestId != _fetchRequestId) return;
      final body = res.data['body'] ?? res.data;
      List<CustomerOrder> fetched = [];
      if (body is List) {
        fetched = body
            .map((e) => CustomerOrder.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (body is Map) {
        final list = body['orders'] ??
            body['data'] ??
            body['items'] ??
            body['results'] ??
            body['order'] ??
            body['product'];
        if (list is List) {
          fetched = list
              .map((e) => CustomerOrder.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }
      final pagination = res.data['pagination'];
      final total = pagination is Map && pagination['total'] is num
          ? (pagination['total'] as num).toInt()
          : fetched.length;
      _page = nextPage;
      _total = total;
      orders = loadMore ? [...orders, ...fetched] : fetched;
    } on DioException catch (e) {
      error = e.message ?? "";
      if (!loadMore) orders = [];
    } catch (e) {
      if (requestId != _fetchRequestId) return;
      error = e.toString();
      if (!loadMore) orders = [];
    }
    if (requestId == _fetchRequestId) {
      loading = false;
      loadingMore = false;
      notifyListeners();
    }
  }

  List<CustomerOrder> byStatus(String? status) {
    if (status == null || status == 'All') return orders;
    String want = status.toLowerCase();
    return orders.where((o) {
      final s = (o.status ?? '').toString().toLowerCase();
      final canonical = _canonicalStatus(s).toLowerCase();
      return canonical == want;
    }).toList();
  }

  String _canonicalStatus(String s) {
    final lower = s.toLowerCase();
    if (lower.contains('pend')) return 'Pending';
    if (lower.contains('confirm')) return 'Confirmed';
    if (lower.contains('prepar')) return 'Preparing';
    if (lower.contains('ready')) return 'Ready';
    if (lower.contains('complete')) return 'Completed';
    if (lower.contains('cancel')) return 'Cancelled';
    return s.isNotEmpty ? s[0].toUpperCase() + s.substring(1) : s;
  }

  Future<CustomerOrder?> getById(String id) async {
    try {
      final res = await _api.getOrderById(id);
      final body = res.data['body'] ?? res.data;
      if (body is Map<String, dynamic>) {
        return CustomerOrder.fromJson(body);
      }
    } catch (_) {}
    try {
      return orders.firstWhere((o) => o.pathId == id);
    } catch (_) {
      return null;
    }
  }

  /// POST /api/order
  Future<CustomerOrder?> placeOrder(Map<String, dynamic> payload) async {
    loading = true;
    error = null;
    lastCreated = null;
    notifyListeners();
    try {
      final res = await _api.createOrder(payload);
      final data = res.data;
      final body = data['body'] ?? data['data'] ?? data;
      if (body is Map<String, dynamic>) {
        lastCreated = CustomerOrder.fromJson(body);
      }
      await fetch();
      loading = false;
      notifyListeners();
      return lastCreated;
    } catch (e) {
      error = e.toString();
      loading = false;
      notifyListeners();
      return null;
    }
  }

  void clearError() {
    error = null;
    notifyListeners();
  }
}
