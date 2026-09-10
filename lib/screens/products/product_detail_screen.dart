import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/models/product.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? _product;
  bool _loading = true;
  int _qty = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await context.read<ProductProvider>().getById(widget.productId);
    if (mounted) {
      setState(() {
        _product = p;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Product not found')),
      );
    }

    final p = _product!;
    final branchId = context.watch<BranchProvider>().activeBranchId;
    final stock = p.stockForBranch(branchId);
    final cart = context.read<CartProvider>();
    final currency = context.watch<CountryProvider>().currency;
    final rates = context.watch<CurrencyRateProvider>();
    final resolvedPrice = rates.resolvePrice(p.prices, currency);

    return Scaffold(
      appBar: AppBar(title: Text(p.productName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 1.2,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: p.imageUrl != null && p.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(p.imageUrl!.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.image, size: 64)),
                    )
                  : const Icon(Icons.shopping_bag,
                      size: 64, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
          Text(p.productName, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          // Text('Code: ${p.code}'),
          if ((p.unit ?? '').isNotEmpty) Text('Unit: ${p.unit}'),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              text: rates.formatAmount(
                resolvedPrice?.amount ?? 0,
                resolvedPrice?.currency,
              ),
              children: [
                if (rates.usdReference(resolvedPrice) != null)
                  TextSpan(
                    text: '  (${rates.usdReference(resolvedPrice)})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                        ),
                  ),
              ],
            ),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            stock > 0 ? 'Available: $stock' : 'Out of stock',
            style: TextStyle(
              color: stock > 0 ? Colors.green : Colors.red,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Text(p.description ?? 'No description',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          if (stock > 0) ...[
            Row(
              children: [
                Text((p.unit ?? '').isNotEmpty
                    ? 'Quantity (${p.unit})'
                    : 'Quantity'),
                const Spacer(),
                IconButton(
                  onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$_qty', style: const TextStyle(fontSize: 18)),
                IconButton(
                  onPressed: _qty < stock ? () => setState(() => _qty++) : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Add to Cart'),
                onPressed: () async {
                  final err = await cart.add(
                    p,
                    qty: _qty,
                    branchId: branchId,
                    maxStock: stock,
                    unitPrice: resolvedPrice?.amount,
                    currency: resolvedPrice?.currency,
                    isConverted: resolvedPrice?.converted ?? false,
                    usdPrice: resolvedPrice?.usdAmount,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err ?? 'Added to cart')),
                    );
                    if (err == null) Navigator.pop(context);
                  }
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
