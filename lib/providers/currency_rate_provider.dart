import 'package:flutter/foundation.dart';
import 'package:retail_customer/models/product.dart';
import 'package:retail_customer/services/api_service.dart';
import 'package:retail_customer/utils/formatters.dart' as fmt;

/// A product price resolved for the user's region. [converted] marks prices
/// derived from the USD amount via exchange rate instead of an exact entry.
class ResolvedPrice {
  final double amount;
  final String? currency;
  final bool converted;
  final double? usdAmount;

  const ResolvedPrice({
    required this.amount,
    this.currency,
    this.converted = false,
    this.usdAmount,
  });
}

class CurrencyRateProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  Map<String, double> _rates = {};
  bool _isLoading = false;

  Map<String, double> get rates => Map.unmodifiable(_rates);
  bool get isLoading => _isLoading;
  bool get hasRates => _rates.isNotEmpty;

  /// Units of [code] per 1 USD (USD itself is always 1).
  double? rateFor(String? code) {
    if (code == null || code.isEmpty) return null;
    final upper = code.toUpperCase();
    if (upper == 'USD') return 1;
    return _rates[upper];
  }

  /// GET /api/v1/currencyRates — called after login success.
  Future<void> loadRates({bool force = false}) async {
    if (_isLoading) return;
    if (!force && _rates.isNotEmpty) return;
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _api.getCurrencyRates();
      _rates = _parseRates(res.data);
    } catch (_) {
      // Keep any previously loaded rates on failure.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Map<String, double> _parseRates(dynamic data) {
    final parsed = <String, double>{};
    dynamic body = data;
    if (body is Map) {
      body = body['body'] ?? body['data'] ?? body['rates'] ?? body;
    }
    if (body is List) {
      for (final item in body.whereType<Map>()) {
        final entry = Map<String, dynamic>.from(item);
        final code = (entry['currency'] ??
                entry['code'] ??
                entry['currency_code'] ??
                entry['currencyCode'])
            ?.toString();
        final rate = _toDouble(entry['rate'] ??
            entry['value'] ??
            entry['rate_value'] ??
            entry['exchange_rate']);
        if (code != null && code.isNotEmpty && rate != null) {
          parsed[code.toUpperCase()] = rate;
        }
      }
    } else if (body is Map) {
      body.forEach((key, value) {
        final code = key.toString().toUpperCase();
        if (value is num) {
          parsed[code] = value.toDouble();
        } else if (value is Map) {
          final entry = Map<String, dynamic>.from(value);
          final rate =
              _toDouble(entry['rate'] ?? entry['value'] ?? entry['rate_value']);
          if (rate != null) parsed[code] = rate;
        }
      });
    }
    return parsed;
  }

  double? _toDouble(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('${value ?? ''}');

  /// Price in the user's region currency. When the product's price list has
  /// no entry for it, the USD price is converted using the loaded rates
  /// (usd amount * rate). Falls back to MMK, then the first price.
  ResolvedPrice? resolvePrice(
      Iterable<ProductPrice> prices, String? targetCurrency) {
    final list = prices.toList();
    if (list.isEmpty) return null;
    final target = targetCurrency?.toUpperCase();

    if (target != null && target.isNotEmpty) {
      for (final price in list) {
        if (price.currency.toUpperCase() == target) {
          return ResolvedPrice(
            amount: price.amount,
            currency: price.currency,
          );
        }
      }
      final usdRate = rateFor(target);
      if (usdRate != null) {
        for (final price in list) {
          if (price.currency.toUpperCase() == 'USD') {
            return ResolvedPrice(
              amount: price.amount * usdRate,
              currency: target,
              converted: true,
              usdAmount: price.amount,
            );
          }
        }
      }
    }
    for (final price in list) {
      if (price.currency.toUpperCase() == 'MMK') {
        return ResolvedPrice(amount: price.amount, currency: price.currency);
      }
    }
    return ResolvedPrice(
        amount: list.first.amount, currency: list.first.currency);
  }

  /// "USD 12.50" style reference for converted prices, otherwise null.
  String? usdReference(ResolvedPrice? price) {
    if (price == null || !price.converted || price.usdAmount == null) {
      return null;
    }
    return 'USD ${fmt.formatDecimal(price.usdAmount!)}';
  }

  /// Grouped amount with currency code, e.g. "1,234,560 MMK".
  String formatAmount(num amount, String? currency) =>
      fmt.formatPrice(amount, currency);
}
