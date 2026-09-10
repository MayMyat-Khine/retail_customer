class CustomerOrder {
  final String? id;
  final String? mongoId;
  final String branchId;
  final String? customerId;
  final List<OrderLine> purchaseProducts;
  final double subtotal;
  final double discount;
  final double totalAmount;
  final String paymentMethod;
  final String status;
  final String? address;
  final String? notes;
  final String? createdAt;
  final String? updatedAt;

  CustomerOrder({
    this.id,
    this.mongoId,
    required this.branchId,
    this.customerId,
    required this.purchaseProducts,
    required this.subtotal,
    this.discount = 0,
    required this.totalAmount,
    required this.paymentMethod,
    required this.status,
    this.address,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  String get pathId => id ?? mongoId ?? '';

  int get totalItems => purchaseProducts.fold(0, (s, e) => s + e.quantity);

  factory CustomerOrder.fromJson(Map<String, dynamic> json) {
    return CustomerOrder(
      id: json['id']?.toString(),
      mongoId: json['_id']?.toString(),
      branchId: json['branch_id']?.toString() ?? '',
      customerId: json['customer_id']?.toString(),
      purchaseProducts: json['purchase_products'] != null
          ? (json['purchase_products'] as List)
              .map((e) => OrderLine.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
      subtotal:
          (json['subtotal'] is num) ? (json['subtotal'] as num).toDouble() : 0,
      discount:
          (json['discount'] is num) ? (json['discount'] as num).toDouble() : 0,
      totalAmount: (json['total_amount'] is num)
          ? (json['total_amount'] as num).toDouble()
          : 0,
      paymentMethod: json['payment_method']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Pending',
      address: json['address'],
      notes: json['notes']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class OrderLine {
  final String id;
  final int quantity;
  final double? price;
  final double? subtotal;
  final String? unit;

  OrderLine({
    required this.id,
    required this.quantity,
    this.price,
    this.subtotal,
    this.unit,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) {
    return OrderLine(
      id: json['id']?.toString() ?? '',
      quantity: json['quantity'] is int
          ? json['quantity']
          : int.tryParse('${json['quantity']}') ?? 0,
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : null,
      subtotal: (json['subtotal'] is num)
          ? (json['subtotal'] as num).toDouble()
          : null,
      unit: (json['unit'] ?? json['unit_name'] ?? json['uom'])?.toString(),
    );
  }
}
