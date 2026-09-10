import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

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

    if (cart.isEmpty) return;
    if (_addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add Address')));
      return;
    }

    final branchId = branch.activeBranchId ?? AppConstants.onlineBranchId;
    final subtotal = cart.subtotal.toInt();
    final discount = 0;
    final totalAmount = subtotal - discount;
    setState(() => _submitting = true);
    final payload = {
      'branch_id': branchId,
      'purchase_products': cart.items.map((i) => {'id': i.productId, 'quantity': i.quantity}).toList(),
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
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => VoucherScreen(order: order)));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(orderProv.error ?? 'Order failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final branch = context.watch<BranchProvider>();
    final countries = context.watch<CountryProvider>();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(backgroundColor: _bg, title: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w700))),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              // Order Summary
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Order Summary', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
                    const SizedBox(height: 12),
                    ...cart.items.map((i) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(child: Text('${i.productName}  ${withUnit(i.quantity, i.unit)}', style: const TextStyle(fontSize: 13, color: Color(0xFF111827)))),
                              Text('${countries.formatPrice(i.unitPrice, code: i.currency)}${i.usdReference != null ? " (${i.usdReference})" : ""}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        )),
                    const Divider(height: 20),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total', style: TextStyle(fontWeight: FontWeight.w700)), Text(countries.formatPrice(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w800, color: _rose))]),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Shipping address card
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Shipping Address', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(labelText: 'Delivery Address', hintText: 'Street, city, ...'),
                      maxLines: 2,
                    ),
                    if (branch.branches.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: branch.activeBranchId,
                        decoration: const InputDecoration(labelText: 'Branch'),
                        items: branch.branches.map((b) => DropdownMenuItem(value: b.pathId, child: Text(b.name))).toList(),
                        onChanged: (id) {
                          if (id == null) return;
                          final b = branch.branches.firstWhere((e) => e.pathId == id);
                          branch.setActive(b);
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Payment method card
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Payment Method', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
                    const SizedBox(height: 8),
                    ...['Cash', 'KbzPay', 'Card'].map((m) => RadioListTile<String>(
                          value: m,
                          groupValue: _payment,
                          onChanged: (v) => setState(() => _payment = v ?? 'Cash'),
                          title: Text(m, style: const TextStyle(fontSize: 13)),
                          activeColor: _rose,
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Notes
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Additional Notes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
                    const SizedBox(height: 12),
                    TextField(controller: _notesCtrl, decoration: const InputDecoration(hintText: 'Any notes for delivery...'), maxLines: 2),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: _rose, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: _submitting ? null : _placeOrder,
                    child: _submitting
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Place Order', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
