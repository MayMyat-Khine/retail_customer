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

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cart'),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear cart?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('No')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Yes')),
                    ],
                  ),
                );
                if (ok == true) await cart.clear();
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: cart.isEmpty
          ? const Center(child: Text('Your cart is empty'))
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: cart.items.length,
                    itemBuilder: (context, i) {
                      final item = cart.items[i];
                      final max = maxStock(item.productId);
                      return Dismissible(
                        key: Key(item.productId),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => cart.remove(item.productId),
                        child: Card(
                          child: ListTile(
                            title: Text(item.productName),
                            subtitle: Text(
                              '${countries.formatPrice(item.unitPrice, code: item.currency)}'
                              '${item.usdReference != null ? " (${item.usdReference})" : ""}'
                              ' × ${withUnit(item.quantity, item.unit)} = ${countries.formatPrice(item.subtotal, code: item.currency)}'
                              '${max < item.quantity ? " ⚠ exceeds stock ($max)" : ""}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove),
                                  onPressed: () => cart.updateQty(
                                    item.productId,
                                    item.quantity - 1,
                                    maxStock: max,
                                  ),
                                ),
                                Text('${item.quantity}'),
                                IconButton(
                                  icon: const Icon(Icons.add),
                                  onPressed: item.quantity < max
                                      ? () => cart.updateQty(
                                            item.productId,
                                            item.quantity + 1,
                                            maxStock: max,
                                          )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Subtotal',
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(
                              countries.formatPrice(cart.subtotal),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              // stock validation
                              for (final item in cart.items) {
                                final max = maxStock(item.productId);
                                if (item.quantity > max) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          '${item.productName}: only $max left'),
                                    ),
                                  );
                                  return;
                                }
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const CheckoutScreen()),
                              );
                            },
                            child: const Text('Checkout'),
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
}
