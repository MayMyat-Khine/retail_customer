class Product {
  final String? id;
  final String? mongoId;
  final String productName;
  final List<dynamic> branchId;
  final String? description;
  final String code;
  final String? unit; // unit of measure, e.g. pcs / box / kg
  final List<ProductPrice> prices;
  final List<StockItem>? stocks;
  final List? imageUrl; // optional if backend adds later

  Product(
      {this.id,
      this.mongoId,
      required this.productName,
      required this.branchId,
      this.description,
      required this.code,
      this.prices = const [],
      this.stocks,
      this.imageUrl,
      this.unit});

  String get pathId => id ?? mongoId ?? '';

  /// Uses the customer's region currency when available, then MMK, then first.
  ProductPrice? priceForCurrency(String? preferredCurrency) {
    if (preferredCurrency != null && preferredCurrency.isNotEmpty) {
      for (final price in prices) {
        if (price.currency.toUpperCase() == preferredCurrency.toUpperCase()) {
          return price;
        }
      }
    }
    for (final price in prices) {
      if (price.currency.toUpperCase() == 'MMK') return price;
    }
    return prices.isEmpty ? null : prices.first;
  }

  ProductPrice? get selectedPrice => priceForCurrency(null);

  double? get price => selectedPrice?.amount;

  String? get currency => selectedPrice?.currency;

  int stockForBranch(String? branchId) {
    if (stocks == null || stocks!.isEmpty) return 0;
    if (branchId == null) {
      return stocks!.fold(0, (s, e) => s + e.stock);
    }
    final match = stocks!.where((s) => s.branchId == branchId);
    return match.isEmpty ? 0 : match.first.stock;
  }

  bool isLowStock(String? branchId) {
    if (stocks == null || branchId == null) return false;
    final match = stocks!.where((s) => s.branchId == branchId);
    if (match.isEmpty) return false;
    return match.first.stock <= match.first.lowStock;
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id']?.toString(),
      mongoId: json['_id']?.toString(),
      productName: json['product_name']?.toString() ?? '',
      branchId: json['branch_id'] is List ? json['branch_id'] : [],
      description: json['description']?.toString(),
      code: json['code']?.toString() ?? '',
      unit: (json['unit'] ??
              json['unit_name'] ??
              json['uom'] ??
              json['unit_of_measure'])
          ?.toString(),
      prices: ProductPrice.listFromJson(json['price']),
      stocks: json['stocks'] != null
          ? (json['stocks'] as List)
              .map((e) => StockItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : null,
      imageUrl: json['images'] ?? [],
    );
  }

  Map<String, dynamic> toCacheJson() => {
        'id': id,
        '_id': mongoId,
        'product_name': productName,
        'branch_id': branchId,
        'description': description,
        'code': code,
        'unit': unit,
        'price': prices.map((price) => price.toJson()).toList(),
        'stocks': stocks
            ?.map((s) => {
                  'id': s.id,
                  '_id': s.mongoId,
                  'product_id': s.productId,
                  'branch_id': s.branchId,
                  'stock': s.stock,
                  'low_stock': s.lowStock,
                })
            .toList(),
        'image_url': imageUrl,
      };
}

class ProductPrice {
  final double amount;
  final String currency;

  const ProductPrice({required this.amount, required this.currency});

  factory ProductPrice.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    return ProductPrice(
      amount: rawAmount is num
          ? rawAmount.toDouble()
          : double.tryParse(rawAmount?.toString() ?? '') ?? 0,
      currency: json['currency']?.toString() ?? '',
    );
  }

  static List<ProductPrice> listFromJson(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => ProductPrice.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    // Supports cached products that used the former numeric price format.
    if (value is num) {
      return [ProductPrice(amount: value.toDouble(), currency: '')];
    }

    return const [];
  }

  Map<String, dynamic> toJson() => {
        'amount': amount,
        'currency': currency,
      };
}

class StockItem {
  final String? id;
  final String? mongoId;
  final String? productId;
  final String? branchId;
  final int stock;
  final int lowStock;

  StockItem({
    this.id,
    this.mongoId,
    this.productId,
    this.branchId,
    required this.stock,
    required this.lowStock,
  });

  factory StockItem.fromJson(Map<String, dynamic> json) {
    return StockItem(
      id: json['id']?.toString(),
      mongoId: json['_id']?.toString(),
      productId: json['product_id']?.toString(),
      branchId: json['branch_id']?.toString(),
      stock: json['stock'] is int
          ? json['stock']
          : int.tryParse('${json['stock']}') ?? 0,
      lowStock: json['low_stock'] is int
          ? json['low_stock']
          : int.tryParse('${json['low_stock']}') ?? 0,
    );
  }
}
