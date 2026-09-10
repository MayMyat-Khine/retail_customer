import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:retail_customer/models/cart_item.dart';
import 'package:retail_customer/models/product.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CartProvider with ChangeNotifier {
  final List<CartItem> _items = [];
  bool _loaded = false;

  List<CartItem> get items => List.unmodifiable(_items);
  int get itemCount => _items.fold(0, (s, i) => s + i.quantity);
  double get subtotal => _items.fold(0.0, (s, i) => s + i.subtotal);
  bool get isEmpty => _items.isEmpty;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.cartKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        _items.clear();
        _items.addAll(
            list.map((e) => CartItem.fromJson(Map<String, dynamic>.from(e))));
      } catch (_) {}
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.cartKey,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
  }

  /// Add / increment. Caps quantity by [maxStock] if provided.
  /// [unitPrice]/[currency] come pre-resolved for the user's region
  /// (exact price or USD * rate) via CurrencyRateProvider. [isConverted]/
  /// [usdPrice] flag rate-converted prices for the UI.
  Future<String?> add(
    Product product, {
    int qty = 1,
    String? branchId,
    int? maxStock,
    double? unitPrice,
    String? currency,
    bool isConverted = false,
    double? usdPrice,
  }) async {
    final id = product.pathId;
    if (id.isEmpty) return 'Invalid product';
    final idx = _items.indexWhere((i) => i.productId == id);
    final current = idx >= 0 ? _items[idx].quantity : 0;
    final next = current + qty;
    if (maxStock != null && next > maxStock) {
      return 'Only $maxStock in stock';
    }
    if (idx >= 0) {
      _items[idx].quantity = next;
    } else {
      _items.add(CartItem(
        productId: id,
        productName: product.productName,
        unitPrice: unitPrice ?? product.priceForCurrency(null)?.amount ?? 0,
        currency: currency ?? product.priceForCurrency(null)?.currency,
        isConverted: isConverted,
        usdPrice: usdPrice,
        unit: product.unit,
        quantity: qty,
        branchId: branchId,
        code: product.code,
        imageUrl: product.imageUrl,
      ));
    }
    await _persist();
    notifyListeners();
    return null;
  }

  Future<String?> updateQty(String productId, int qty, {int? maxStock}) async {
    final idx = _items.indexWhere((i) => i.productId == productId);
    if (idx < 0) return null;
    if (qty <= 0) {
      _items.removeAt(idx);
    } else {
      if (maxStock != null && qty > maxStock) {
        return 'Only $maxStock in stock';
      }
      _items[idx].quantity = qty;
    }
    await _persist();
    notifyListeners();
    return null;
  }

  Future<void> remove(String productId) async {
    _items.removeWhere((i) => i.productId == productId);
    await _persist();
    notifyListeners();
  }

  Future<void> clear() async {
    _items.clear();
    await _persist();
    notifyListeners();
  }
}
