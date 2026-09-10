import 'package:retail_customer/utils/formatters.dart';

class CartItem {
  final String productId;
  final String productName;
  final double unitPrice;
  final String? currency;

  /// True when [unitPrice] was derived from USD * exchange rate.
  final bool isConverted;
  final double? usdPrice;
  final String? unit; // unit of measure, e.g. pcs / box / kg
  int quantity;
  final String? branchId;
  final String? code;
  final List? imageUrl;

  CartItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    this.currency,
    this.isConverted = false,
    this.usdPrice,
    this.unit,
    this.quantity = 1,
    this.branchId,
    this.code,
    this.imageUrl,
  });

  /// "USD 12.50" style reference for converted prices.
  String? get usdReference => !isConverted || usdPrice == null
      ? null
      : 'USD ${formatDecimal(usdPrice!)}';

  double get subtotal => unitPrice * quantity;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'productName': productName,
        'unitPrice': unitPrice,
        'currency': currency,
        'isConverted': isConverted,
        'usdPrice': usdPrice,
        'unit': unit,
        'quantity': quantity,
        'branchId': branchId,
        'code': code,
        'imageUrl': imageUrl,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      productId: json['productId']?.toString() ?? '',
      productName: json['productName']?.toString() ?? '',
      unitPrice: (json['unitPrice'] is num)
          ? (json['unitPrice'] as num).toDouble()
          : double.tryParse('${json['unitPrice']}') ?? 0,
      quantity: json['quantity'] is int
          ? json['quantity']
          : int.tryParse('${json['quantity']}') ?? 1,
      currency: json['currency']?.toString(),
      isConverted: json['isConverted'] == true,
      usdPrice: (json['usdPrice'] is num)
          ? (json['usdPrice'] as num).toDouble()
          : double.tryParse('${json['usdPrice']}'),
      unit: json['unit']?.toString(),
      branchId: json['branchId']?.toString(),
      code: json['code']?.toString(),
      imageUrl: json['images'] ?? [],
    );
  }
}
