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
  bool _detailsExpanded = true;
  bool _howToExpanded = false;

  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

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
      return const Scaffold(
          backgroundColor: _bg,
          body: Center(child: CircularProgressIndicator(color: _rose)));
    }
    if (_product == null) {
      return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Product not found')));
    }

    final p = _product!;
    final branchId = context.watch<BranchProvider>().activeBranchId;
    final stock = p.stockForBranch(branchId);
    final cart = context.read<CartProvider>();
    final currency = context.watch<CountryProvider>().currency;
    final rates = context.watch<CurrencyRateProvider>();
    final resolvedPrice = rates.resolvePrice(p.prices, currency);
    final priceText =
        rates.formatAmount(resolvedPrice?.amount ?? 0, resolvedPrice?.currency);
    final usdRef = rates.usdReference(resolvedPrice);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Image area with overlay buttons
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    Container(
                      height: 340,
                      width: double.infinity,
                      color: const Color(0xFFFFF1F2),
                      child: p.imageUrl != null && p.imageUrl!.isNotEmpty
                          ? Image.network(p.imageUrl!.first,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.image,
                                  size: 64,
                                  color: Colors.grey))
                          : const Icon(Icons.shopping_bag,
                              size: 64, color: Colors.grey),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _roundBtn(Icons.arrow_back,
                                onTap: () => Navigator.pop(context)),
                            _roundBtn(Icons.favorite_border),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // // Brand / rating row (brand placeholder)
                      // Row(
                      //   children: [
                      //     Container(
                      //       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      //       decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(8)),
                      //       child: const Text('BEAUTY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _rose, letterSpacing: 0.8)),
                      //     ),
                      //     const Spacer(),
                      //     const Icon(Icons.star, size: 16, color: Color(0xFFF59E0B)),
                      //     const SizedBox(width: 4),
                      //     const Text('4.8', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      //     const SizedBox(width: 2),
                      //     Text('(128)', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                      //   ],
                      // ),
                      // const SizedBox(height: 10),
                      Text(p.productName,
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827))),
                      if ((p.unit ?? '').isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(p.unit!,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFF6B7280))),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(priceText,
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: _rose)),
                          if (usdRef != null) ...[
                            const SizedBox(width: 8),
                            Text(usdRef,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade500)),
                          ],
                          const Spacer(),
                          Text(stock > 0 ? 'In stock: $stock' : 'Out of stock',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      stock > 0 ? Colors.green : Colors.red)),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (stock > 0)
                        Row(
                          children: [
                            const Text('Quantity',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF111827))),
                            if ((p.unit ?? '').isNotEmpty)
                              Text(' (${p.unit})',
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFF6B7280))),
                            const Spacer(),
                            _qtyBtn(Icons.remove,
                                enabled: _qty > 1,
                                onTap: () => setState(() => _qty--)),
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                child: Text('$_qty',
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700))),
                            _qtyBtn(Icons.add,
                                enabled: _qty < stock,
                                onTap: () => setState(() => _qty++)),
                          ],
                        ),
                      const SizedBox(height: 20),
                      // Accordions
                      _accordion(
                        title: 'Product Details',
                        expanded: _detailsExpanded,
                        onTap: () => setState(
                            () => _detailsExpanded = !_detailsExpanded),
                        child: Text(
                            p.description ??
                                'No description available for this product.',
                            style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6B7280),
                                height: 1.5)),
                      ),
                      const SizedBox(height: 12),
                      _accordion(
                        title: 'How to Use',
                        expanded: _howToExpanded,
                        onTap: () =>
                            setState(() => _howToExpanded = !_howToExpanded),
                        child: const Text(
                            'Apply a small amount to clean skin and massage gently until absorbed. Use daily for best results.',
                            style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6B7280),
                                height: 1.5)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Fixed bottom Add to Cart
          if (stock > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _rose,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16))),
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
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(err ?? 'Added to cart'),
                              backgroundColor:
                                  err == null ? _rose : Colors.red));
                          if (err == null) Navigator.pop(context);
                        }
                      },
                      child: const Text('Add to Cart',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)
            ]),
        child: Icon(icon, size: 20, color: const Color(0xFF111827)),
      ),
    );
  }

  Widget _qtyBtn(IconData icon,
      {required bool enabled, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: enabled ? Colors.white : Colors.grey.shade100,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Icon(icon,
            size: 18, color: enabled ? const Color(0xFF111827) : Colors.grey),
      ),
    );
  }

  Widget _accordion(
      {required String title,
      required bool expanded,
      required VoidCallback onTap,
      required Widget child}) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFFFAF6F3),
          borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827))),
                  const Spacer(),
                  Icon(
                      expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: const Color(0xFF6B7280)),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: child),
        ],
      ),
    );
  }
}
