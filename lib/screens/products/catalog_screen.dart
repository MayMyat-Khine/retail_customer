import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/screens/products/product_detail_screen.dart';
// error dialog handled in build via post frame callback

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreWhenNeeded);
  }

  void _loadMoreWhenNeeded() {
    if (_scrollController.position.extentAfter >= 300) return;
    final prod = context.read<ProductProvider>();
    // Don't hit the API once the loaded page has reached the server's total,
    // or while a request is already in flight.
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

    // Show error dialog if provider reports an error
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if (prod.error != null && prod.error!.isNotEmpty) {
    //     showDialog<void>(
    //       context: context,
    //       builder: (ctx) => AlertDialog(
    //         title: const Text('Error'),
    //         content: Text(prod.error!),
    //         actions: [
    //           TextButton(
    //             onPressed: () => Navigator.pop(ctx),
    //             child: const Text('OK'),
    //           ),
    //         ],
    //       ),
    //     );
    //     prod.clearError();
    //   }
    // });

    return Scaffold(
      appBar: AppBar(
        title:
            // branch.branches.isNotEmpty
            //     ? DropdownButtonHideUnderline(
            //         child: DropdownButton<String>(
            //           value: branch.activeBranchId,
            //           items: branch.branches
            //               .map((b) => DropdownMenuItem(
            //                     value: b.pathId,
            //                     child: Text(
            //                       b.name,
            //                       style: TextStyle(
            //                         fontWeight: branch.activeBranchId == b.pathId
            //                             ? FontWeight.bold
            //                             : FontWeight.normal,
            //                       ),
            //                     ),
            //                   ))
            //               .toList(),
            //           onChanged: (id) {
            //             if (id == null) return;
            //             final b = branch.branches.firstWhere((e) => e.pathId == id);
            //             branch.setActive(b);
            //             prod.fetch(branchId: id);
            //           },
            //         ),
            //       )
            //     :
            const Text('Shop'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                prod.fetchProducts(branchId: branch.activeBranchId),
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
                  onPressed: () =>
                      prod.fetchProducts(branchId: branch.activeBranchId),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Search products',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _debounce?.cancel();
                            _search.clear();
                            prod.fetchProducts(
                                branchId: branch.activeBranchId, search: "");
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
                }),
          ),
          Expanded(
            child: prod.loading && prod.products.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : prod.products.isEmpty
                    ? const Center(child: Text('No products'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        controller: _scrollController,
                        itemCount:
                            prod.products.length + (prod.loadingMore ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (i == prod.products.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }
                          final p = prod.products[i];
                          final stock = p.stockForBranch(branch.activeBranchId);
                          final low = p.isLowStock(branch.activeBranchId);
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ProductDetailScreen(
                                        productId: p.pathId),
                                  ),
                                );
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: Container(
                                      color: Colors.grey.shade200,
                                      child: p.imageUrl != null &&
                                              p.imageUrl!.isNotEmpty
                                          ? Image.network(p.imageUrl!.first,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(Icons.image,
                                                      size: 48))
                                          : const Icon(Icons.shopping_bag,
                                              size: 48, color: Colors.grey),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.productName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600),
                                        ),
                                        if ((p.unit ?? '').isNotEmpty)
                                          Text(
                                            p.unit!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        Builder(builder: (context) {
                                          final resolved = rates.resolvePrice(
                                              p.prices, currency);
                                          final usdRef =
                                              rates.usdReference(resolved);
                                          return Text.rich(
                                            TextSpan(
                                              text: rates.formatAmount(
                                                resolved?.amount ?? 0,
                                                resolved?.currency,
                                              ),
                                              children: [
                                                if (usdRef != null)
                                                  TextSpan(
                                                    text: '  ($usdRef)',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            style: TextStyle(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          );
                                        }),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                stock > 0
                                                    ? (low
                                                        ? 'Low stock'
                                                        : 'In stock')
                                                    : 'Out of stock',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: stock <= 0
                                                      ? Colors.red
                                                      : low
                                                          ? Colors.orange
                                                          : Colors.green,
                                                ),
                                              ),
                                            ),
                                            // IconButton(
                                            //   iconSize: 20,
                                            //   padding: EdgeInsets.zero,
                                            //   constraints:
                                            //       const BoxConstraints(),
                                            //   icon: const Icon(
                                            //       Icons.add_shopping_cart),
                                            //   onPressed: stock > 0
                                            //       ? () async {
                                            //           final err =
                                            //               await cart.add(
                                            //             p,
                                            //             branchId: branch
                                            //                 .activeBranchId,
                                            //             maxStock: stock,
                                            //           );
                                            //           if (context.mounted) {
                                            //             ScaffoldMessenger.of(
                                            //                     context)
                                            //                 .showSnackBar(
                                            //               SnackBar(
                                            //                 content: Text(err ??
                                            //                     'Added to cart'),
                                            //                 duration:
                                            //                     const Duration(
                                            //                         seconds: 1),
                                            //               ),
                                            //             );
                                            //           }
                                            //         }
                                            //       : null,
                                            // ),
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
