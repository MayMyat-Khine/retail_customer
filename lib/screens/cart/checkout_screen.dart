import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/order_provider.dart';
import 'package:retail_customer/screens/orders/voucher_screen.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:retail_customer/utils/formatters.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _payment = 'Cash';
  bool _submitting = false;

  @override
  void dispose() {
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final cart = context.read<CartProvider>();
    final branch = context.read<BranchProvider>();
    final orderProv = context.read<OrderProvider>();
    final currency = context.read<CountryProvider>().currency;

    // if (branch.activeBranchId == null) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('Select a branch first')),
    //   );
    //   return;
    // }
    if (cart.isEmpty) return;

    // final notesParts = <String>[];
    if (_addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add Address')),
      );
      return;
    }
    // if (_notesCtrl.text.trim().isNotEmpty) {
    //   notesParts.add('Notes: ${_notesCtrl.text.trim()}');
    // }

    final branchId = branch.activeBranchId ?? AppConstants.onlineBranchId;
    final subtotal = cart.subtotal.toInt();
    final discount = 0;
    final totalAmount = subtotal - discount;
    setState(() => _submitting = true);
    final payload = {
      'branch_id': branchId,
      'purchase_products': cart.items
          .map((i) => {
                'id': i.productId,
                'quantity': i.quantity,
              })
          .toList(),
      'subtotal': subtotal,
      'discount': discount,
      'total_amount': totalAmount,
      if (currency != null && currency.isNotEmpty) 'currency': currency,
      'payment_method': _payment,
      'notes': _notesCtrl.text.trim(),
      'address': _addressCtrl.text.trim()
    };

    final order = await orderProv.placeOrder(payload);
    setState(() => _submitting = false);

    if (order != null && order.id != null && mounted) {
      await cart.clear();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => VoucherScreen(order: order),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(orderProv.error ?? 'Order failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final branch = context.watch<BranchProvider>();
    final countries = context.watch<CountryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Order Summary', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...cart.items.map((i) => ListTile(
                dense: true,
                title: Text(
                  i.productName,
                  style: TextStyle(fontSize: 16),
                ),
                // subtitle: (i.unit ?? '').isNotEmpty
                //     ? Text('Unit: ${i.unit}')
                //     : null,
                trailing: Text(
                  '${withUnit(i.quantity, i.unit)} × ${countries.formatPrice(i.unitPrice, code: i.currency)}'
                  '${i.usdReference != null ? " (${i.usdReference})" : ""}',
                  style: TextStyle(fontSize: 16),
                ),
              )),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text(countries.formatPrice(cart.subtotal),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 24),
          if (branch.branches.isNotEmpty)
            DropdownButtonFormField<String>(
              value: branch.activeBranchId,
              decoration: const InputDecoration(labelText: 'Branch'),
              items: branch.branches
                  .map((b) => DropdownMenuItem(
                        value: b.pathId,
                        child: Text(b.name),
                      ))
                  .toList(),
              onChanged: (id) {
                if (id == null) return;
                final b = branch.branches.firstWhere((e) => e.pathId == id);
                branch.setActive(b);
              },
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(
              labelText: 'Delivery Address',
              hintText: 'Street, city, ...',
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _payment,
            decoration: const InputDecoration(labelText: 'Payment Method'),
            items: ['Cash', 'KbzPay', "Card"]
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) => setState(() => _payment = v ?? 'Cash'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesCtrl,
            decoration: const InputDecoration(labelText: 'Additional Notes'),
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _placeOrder,
              child: _submitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Place Order'),
            ),
          ),
        ],
      ),
    );
  }
}
