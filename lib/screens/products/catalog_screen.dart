import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/screens/products/product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  final String? initialCategoryId;
  final String? initialCategoryName;
  final String? initialBrandId;
  final String? initialBrandName;
  const CatalogScreen(
      {super.key,
      this.initialCategoryId,
      this.initialCategoryName,
      this.initialBrandId,
      this.initialBrandName});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  static const _rose = Color(0xFFF43F5E);

  String? _selectedCategoryId;
  String? _selectedCategoryName;
  String? _selectedBrandId;
  String? _selectedBrandName;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    _selectedCategoryName = widget.initialCategoryName;
    _selectedBrandId = widget.initialBrandId;
    _selectedBrandName = widget.initialBrandName;
    _scrollController.addListener(_loadMoreWhenNeeded);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prod = context.read<ProductProvider>();
      final branchId = context.read<BranchProvider>().activeBranchId;
      final needCategory = _selectedCategoryId != prod.activeCategoryId;
      final needBrand = _selectedBrandId != prod.activeBrandId;
      if (needCategory || needBrand) {
        prod.fetchProducts(
            branchId: branchId,
            categoryId: _selectedCategoryId,
            brandId: _selectedBrandId,
            search: _search.text.trim().isEmpty ? null : _search.text.trim());
      } else if (_selectedCategoryId == null &&
          _selectedBrandId == null &&
          (prod.activeCategoryId != null || prod.activeBrandId != null)) {
        prod.fetchProducts(branchId: branchId, categoryId: null, brandId: null);
      }
    });
  }

  void _loadMoreWhenNeeded() {
    if (_scrollController.position.extentAfter >= 300) return;
    final prod = context.read<ProductProvider>();
    if (!prod.hasMore || prod.loading || prod.loadingMore) return;
    prod.fetchProducts(loadMore: true);
  }

  void _fetchWithFilters({String? search}) {
    final branchId = context.read<BranchProvider>().activeBranchId;
    context.read<ProductProvider>().fetchProducts(
          branchId: branchId,
          search: search,
          categoryId: _selectedCategoryId,
          brandId: _selectedBrandId,
        );
  }

  void _clearCategoryFilter() {
    setState(() {
      _selectedCategoryId = null;
      _selectedCategoryName = null;
    });
    _fetchWithFilters(
        search: _search.text.trim().isEmpty ? null : _search.text.trim());
  }

  void _clearBrandFilter() {
    setState(() {
      _selectedBrandId = null;
      _selectedBrandName = null;
    });
    _fetchWithFilters(
        search: _search.text.trim().isEmpty ? null : _search.text.trim());
  }

  void _clearAllFilters() {
    setState(() {
      _selectedCategoryId = null;
      _selectedCategoryName = null;
      _selectedBrandId = null;
      _selectedBrandName = null;
    });
    _fetchWithFilters(
        search: _search.text.trim().isEmpty ? null : _search.text.trim());
  }

  String get _title {
    if (_selectedBrandName != null && _selectedCategoryName != null)
      return '${_selectedCategoryName!} • ${_selectedBrandName!}';
    return _selectedBrandName ?? _selectedCategoryName ?? 'Shop';
  }

  bool get _hasFilter =>
      _selectedCategoryId != null || _selectedBrandId != null;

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
        title:
            Text(_title, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _fetchWithFilters(
                search:
                    _search.text.trim().isEmpty ? null : _search.text.trim()),
          ),
        ],
      ),
      body: Column(
        children: [
          // if (_hasFilter)
          //   Container(
          //     margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          //     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          //     decoration: BoxDecoration(
          //         color: Colors.white,
          //         borderRadius: BorderRadius.circular(12),
          //         border: Border.all(color: Colors.grey.shade200)),
          //     child: Wrap(
          //       spacing: 8,
          //       runSpacing: 6,
          //       crossAxisAlignment: WrapCrossAlignment.center,
          //       children: [
          //         if (_selectedCategoryId != null)
          //           _filterChip(icon: Icons.category_outlined, label: _selectedCategoryName ?? 'Category', onClear: _clearCategoryFilter),
          //         if (_selectedBrandId != null)
          //           _filterChip(icon: Icons.local_offer_outlined, label: _selectedBrandName ?? 'Brand', onClear: _clearBrandFilter),
          //         if (_selectedCategoryId != null && _selectedBrandId != null)
          //           GestureDetector(
          //             onTap: _clearAllFilters,
          //             child: Container(
          //               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          //               decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(20)),
          //               child: const Text('Clear all', style: TextStyle(fontSize: 12, color: _rose, fontWeight: FontWeight.w600)),
          //             ),
          //           ),
          //       ],
          //     ),
          //   ),
          if (prod.offline || prod.error != null)
            MaterialBanner(
              content: Text(prod.error ?? 'Offline – cached catalog'),
              actions: [
                TextButton(
                  onPressed: () => _fetchWithFilters(
                      search: _search.text.trim().isEmpty
                          ? null
                          : _search.text.trim()),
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
                          _fetchWithFilters(search: "");
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (value) async {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  _fetchWithFilters(
                      search: value.trim().isEmpty ? null : value.trim());
                });
                setState(() {});
              },
            ),
          ),
          Expanded(
            child: prod.loading && prod.products.isEmpty
                ? const Center(child: CircularProgressIndicator(color: _rose))
                : prod.products.isEmpty
                    ? const Center(
                        child: Text('No products',
                            style: TextStyle(color: Color(0xFF6B7280))))
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        controller: _scrollController,
                        itemCount:
                            prod.products.length + (prod.loadingMore ? 1 : 0),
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
                          final resolved =
                              rates.resolvePrice(p.prices, currency);
                          final usdRef = rates.usdReference(resolved);
                          final priceText = rates.formatAmount(
                              resolved?.amount ?? 0, resolved?.currency);

                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProductDetailScreen(productId: p.pathId),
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
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(16)),
                                      child: Container(
                                        color: const Color(0xFFFFF1F2),
                                        child: p.imageUrl != null &&
                                                p.imageUrl!.isNotEmpty
                                            ? Image.network(
                                                p.imageUrl!.first,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const Icon(Icons.image,
                                                        size: 40,
                                                        color: Colors.grey),
                                              )
                                            : const Icon(Icons.shopping_bag,
                                                size: 40, color: Colors.grey),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        10, 8, 10, 10),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(p.productName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF111827))),
                                        if ((p.unit ?? '').isNotEmpty)
                                          Text(p.unit!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Color(0xFF6B7280))),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(priceText,
                                                      style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: _rose)),
                                                  if (usdRef != null)
                                                    Text(usdRef,
                                                        style: const TextStyle(
                                                            fontSize: 10,
                                                            color: Color(
                                                                0xFF6B7280))),
                                                  Text(
                                                    stock > 0
                                                        ? (low
                                                            ? 'Low stock'
                                                            : 'In stock')
                                                        : 'Out of stock',
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        color: stock <= 0
                                                            ? Colors.red
                                                            : low
                                                                ? Colors.orange
                                                                : Colors.green,
                                                        fontWeight:
                                                            FontWeight.w500),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: const BoxDecoration(
                                                  color: _rose,
                                                  shape: BoxShape.circle),
                                              child: const Icon(Icons.add,
                                                  size: 18,
                                                  color: Colors.white),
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

  Widget _filterChip(
      {required IconData icon,
      required String label,
      required VoidCallback onClear}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: const Color(0xFF6B7280)),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF111827))),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: onClear,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
                color: Color(0xFFFFF1F2), shape: BoxShape.circle),
            child: const Icon(Icons.close, size: 12, color: _rose),
          ),
        ),
      ]),
    );
  }
}
