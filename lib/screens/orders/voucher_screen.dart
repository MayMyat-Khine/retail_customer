import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/models/order.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/utils/formatters.dart';

class VoucherScreen extends StatefulWidget {
  final CustomerOrder order;
  const VoucherScreen({super.key, required this.order});

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  Map<String, String> _nameById = {};
  Map<String, String> _unitById = {};
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProductNames());
  }

  Future<void> _loadProductNames() async {
    final prodProv = context.read<ProductProvider>();
    setState(() => _loading = true);
    try {
      await prodProv.fetchProducts(branchId: widget.order.branchId);
    } catch (_) {}
    final names = <String, String>{};
    final units = <String, String>{};
    for (final p in prodProv.products) {
      names[p.pathId] = p.productName;
      if ((p.unit ?? '').isNotEmpty) units[p.pathId] = p.unit!;
    }
    if (mounted) {
      setState(() {
        _nameById = names;
        _unitById = units;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final countries = context.watch<CountryProvider>();
    final order = widget.order;
    DateTime? created;
    if (order.createdAt != null) created = DateTime.tryParse(order.createdAt!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Voucher'),
        // actions: [
        //   IconButton(
        //     icon: const Icon(Icons.share),
        //     onPressed: () {
        //       ScaffoldMessenger.of(context).showSnackBar(
        //         const SnackBar(
        //           content:
        //               Text('Use device screenshot to save/share this receipt'),
        //         ),
        //       );
        //     },
        //   ),
        // ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                // crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'ORDER RECEIPT',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  const Divider(height: 32),
                  _row('Order ID', order.id ?? order.mongoId ?? '—'),
                  _row(
                    'Date',
                    created != null
                        ? DateFormat.yMMMd().add_jm().format(created.toLocal())
                        : '—',
                  ),
                  _row('Status', order.status),
                  _row('Payment', order.paymentMethod),
                  _row('Address', order.address ?? "-"),
                  _row(
                    'Notes',
                    (order.notes != null && order.notes!.trim().isNotEmpty)
                        ? order.notes!
                        : "-",
                  ),
                  const Divider(height: 32),
                  const Text('Items',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...order.purchaseProducts.map((p) {
                    final name = _nameById[p.id];
                    final display = name ??
                        (p.id.length > 12 ? '${p.id.substring(0, 12)}…' : p.id);
                    final unit =
                        (p.unit ?? '').isNotEmpty ? p.unit : _unitById[p.id];
                    final subtotal = countries.formatPrice(
                      p.subtotal ?? ((p.price ?? 0) * p.quantity),
                    );
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                              child: Text(
                                  '$display × ${withUnit(p.quantity, unit)}')),
                          Text(subtotal),
                        ],
                      ),
                    );
                  }).toList(),
                  const Divider(height: 32),
                  _row('Subtotal', countries.formatPrice(order.subtotal)),
                  if (order.discount > 0)
                    _row('Discount', countries.formatPrice(order.discount)),
                  _row('Total', countries.formatPrice(order.totalAmount),
                      bold: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Thank you for your order!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          // OutlinedButton(
          //   onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          //   child: const Text('Back to Shop'),
          // ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.black, fontWeight: FontWeight.w500))),
          Flexible(
            flex: 3,
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ),
        ],
      ),
    );
  }
}
