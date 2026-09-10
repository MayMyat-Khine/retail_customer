import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/screens/products/product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  static const _rose = Color(0xFFF43F5E);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreWhenNeeded);
  }

  void _loadMoreWhenNeeded() {
    if (_scrollController.position.extentAfter >= 300) return;
    final prod = context.read<ProductProvider>();
    if (!prod.hasMore || prod.loading || prod.loadingMore) return;
    prod.fetchProducts(loadMore: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController
      ..removeListener(_loadMoreWhenNeeded)
      ..dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prod = context.watch<ProductProvider>();
    final currency = context.watch<CountryProvider>().currency;
    final rates = context.watch<CurrencyRateProvider>();
    final branch = context.watch<BranchProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F3),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6F3),
        title: const Text('Shop', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => prod.fetchProducts(branchId: branch.activeBranchId),
          ),
        ],
      ),
      body: Column(
        children: [
          if (prod.offline || prod.error != null)
            MaterialBanner(
              content: Text(prod.error ?? 'Offline – cached catalog'),
              actions: [
                TextButton(
                  onPressed: () => prod.fetchProducts(branchId: branch.activeBranchId),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Search products',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
                suffixIcon: _search.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _debounce?.cancel();
                          _search.clear();
                          prod.fetchProducts(branchId: branch.activeBranchId, search: "");
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (value) async {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  prod.fetchProducts(
                    branchId: branch.activeBranchId,
                    search: value.trim().isEmpty ? null : value.trim(),
                  );
                });
                setState(() {});
              },
            ),
          ),
          Expanded(
            child: prod.loading && prod.products.isEmpty
                ? const Center(child: CircularProgressIndicator(color: _rose))
                : prod.products.isEmpty
                    ? const Center(child: Text('No products', style: TextStyle(color: Color(0xFF6B7280))))
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        controller: _scrollController,
                        itemCount: prod.products.length + (prod.loadingMore ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (i == prod.products.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(color: _rose),
                              ),
                            );
                          }
                          final p = prod.products[i];
                          final stock = p.stockForBranch(branch.activeBranchId);
                          final low = p.isLowStock(branch.activeBranchId);
                          final resolved = rates.resolvePrice(p.prices, currency);
                          final usdRef = rates.usdReference(resolved);
                          final priceText = rates.formatAmount(resolved?.amount ?? 0, resolved?.currency);

                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(productId: p.pathId),
                                ),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade100),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                      child: Container(
                                        color: const Color(0xFFFFF1F2),
                                        child: p.imageUrl != null && p.imageUrl!.isNotEmpty
                                            ? Image.network(
                                                p.imageUrl!.first,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 40, color: Colors.grey),
                                              )
                                            : const Icon(Icons.shopping_bag, size: 40, color: Colors.grey),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(p.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF111827))),
                                        if ((p.unit ?? '').isNotEmpty)
                                          Text(p.unit!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(priceText, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _rose)),
                                                  if (usdRef != null) Text(usdRef, style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280))),
                                                  Text(
                                                    stock > 0 ? (low ? 'Low stock' : 'In stock') : 'Out of stock',
                                                    style: TextStyle(fontSize: 10, color: stock <= 0 ? Colors.red : low ? Colors.orange : Colors.green, fontWeight: FontWeight.w500),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: const BoxDecoration(color: _rose, shape: BoxShape.circle),
                                              child: const Icon(Icons.add, size: 18, color: Colors.white),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
