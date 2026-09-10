import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/screens/cart/checkout_screen.dart';
import 'package:retail_customer/utils/formatters.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final branchId = context.watch<BranchProvider>().activeBranchId;
    final products = context.watch<ProductProvider>().products;
    final countries = context.watch<CountryProvider>();

    int maxStock(String productId) {
      try {
        final p = products.firstWhere((e) => e.pathId == productId);
        return p.stockForBranch(branchId);
      } catch (_) {
        return 999;
      }
    }

    String? imageFor(String productId) {
      try {
        final p = products.firstWhere((e) => e.pathId == productId);
        if (p.imageUrl != null && p.imageUrl!.isNotEmpty) return p.imageUrl!.first;
      } catch (_) {}
      return null;
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('My Cart', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear cart?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes')),
                    ],
                  ),
                );
                if (ok == true) await cart.clear();
              },
              child: const Text('Clear', style: TextStyle(color: _rose)),
            ),
        ],
      ),
      body: cart.isEmpty
          ? const Center(child: Text('Your cart is empty', style: TextStyle(color: Color(0xFF6B7280))))
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    itemCount: cart.items.length,
                    itemBuilder: (context, i) {
                      final item = cart.items[i];
                      final max = maxStock(item.productId);
                      final img = imageFor(item.productId);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  color: const Color(0xFFFFF1F2),
                                  child: img != null
                                      ? Image.network(img, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image, color: Colors.grey))
                                      : const Icon(Icons.shopping_bag, color: Colors.grey),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF111827))),
                                    if ((item.unit ?? '').isNotEmpty) Text(item.unit!, style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${countries.formatPrice(item.unitPrice, code: item.currency)}${item.usdReference != null ? " (${item.usdReference})" : ""}',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _rose),
                                    ),
                                    if (max < item.quantity)
                                      Text('⚠ exceeds stock ($max)', style: const TextStyle(fontSize: 11, color: Colors.red)),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  GestureDetector(
                                    onTap: () => cart.remove(item.productId),
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                                      child: const Icon(Icons.delete_outline, size: 16, color: Color(0xFF6B7280)),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    decoration: BoxDecoration(color: const Color(0xFFFAF6F3), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _stepBtn(Icons.remove, onTap: () => cart.updateQty(item.productId, item.quantity - 1, maxStock: max)),
                                        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text('${item.quantity}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                                        _stepBtn(Icons.add, enabled: item.quantity < max, onTap: () => cart.updateQty(item.productId, item.quantity + 1, maxStock: max)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    border: Border(top: BorderSide(color: Colors.grey.shade200)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      children: [
                        _summaryRow('Subtotal', countries.formatPrice(cart.subtotal)),
                        const SizedBox(height: 8),
                        _summaryRow('Shipping', '\$0.00', muted: true),
                        const Divider(height: 20),
                        _summaryRow('Total', countries.formatPrice(cart.subtotal), bold: true, rose: true),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: _rose, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                            onPressed: () {
                              for (final item in cart.items) {
                                final max = maxStock(item.productId);
                                if (item.quantity > max) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.productName}: only $max left')));
                                  return;
                                }
                              }
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen()));
                            },
                            child: const Text('Proceed to Checkout', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _stepBtn(IconData icon, {bool enabled = true, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: enabled ? Colors.white : Colors.grey.shade100, shape: BoxShape.circle),
        child: Icon(icon, size: 14, color: enabled ? const Color(0xFF111827) : Colors.grey),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false, bool rose = false, bool muted = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: muted ? const Color(0xFF6B7280) : const Color(0xFF111827))),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: rose ? _rose : const Color(0xFF111827))),
      ],
    );
  }
}
