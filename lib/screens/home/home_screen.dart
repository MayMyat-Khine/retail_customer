import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/providers/brand_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/providers/category_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/screens/products/catalog_screen.dart';
import 'package:retail_customer/screens/products/product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;
  const HomeScreen({super.key, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  Timer? _debounce;

  static const _rose = Color(0xFFF43F5E);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final catProv = context.read<CategoryProvider>();
      if (catProv.categories.isEmpty && !catProv.loading) {
        catProv.fetchCategories();
      }
      final brandProv = context.read<BrandProvider>();
      if (brandProv.brands.isEmpty && !brandProv.loading) {
        brandProv.fetchBrands();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  IconData _iconForCategory(String name) {
    final l = name.toLowerCase();
    if (l.contains('skin')) return Icons.spa_outlined;
    if (l.contains('make')) return Icons.brush_outlined;
    if (l.contains('hair')) return Icons.content_cut;
    if (l.contains('fragrance') || l.contains('perfume'))
      return Icons.science_outlined;
    if (l.contains('body')) return Icons.face_retouching_natural;
    if (l.contains('nail')) return Icons.back_hand_outlined;
    return Icons.category_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final prod = context.watch<ProductProvider>();
    final cartCount = context.watch<CartProvider>().items.length;
    final auth = context.watch<AuthProvider>();
    final currency = context.watch<CountryProvider>().currency;
    final rates = context.watch<CurrencyRateProvider>();
    final branchId = context.watch<BranchProvider>().activeBranchId;
    final catProv = context.watch<CategoryProvider>();
    final brandProv = context.watch<BrandProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F3),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header: greeting + icons
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, ${auth.customerName ?? 'Beauty'} 👋',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Discover Beauty',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _circleIcon(Icons.notifications_none, hasBadge: true),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => widget.onNavigateTab?.call(3),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _circleIcon(Icons.shopping_bag_outlined),
                          if (cartCount > 0)
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: _rose,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '$cartCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Banner carousel
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(
                  height: 148,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFEDD5), Color(0xFFFFE4E6)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: 12,
                        top: 8,
                        bottom: 8,
                        child: Opacity(
                          opacity: 0.85,
                          child: Image.network(
                            'https://images.unsplash.com/photo-1596462502278-27bfdc403348?w=200',
                            width: 110,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox(width: 110),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 130, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Glow Up Your\nBeauty Routine',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Up to 30% off on skincare',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF6B7280)),
                            ),
                            const Spacer(),
                            SizedBox(
                              height: 32,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _rose,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: () => widget.onNavigateTab?.call(1),
                                child: const Text('Shop Now',
                                    style: TextStyle(fontSize: 12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Search bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _search,
                  decoration: InputDecoration(
                    hintText: 'Search for products...',
                    prefixIcon:
                        const Icon(Icons.search, color: Color(0xFF6B7280)),
                    suffixIcon: _search.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _search.clear();
                              context.read<ProductProvider>().fetchProducts(
                                    branchId: branchId,
                                    search: '',
                                  );
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 400), () {
                      context.read<ProductProvider>().fetchProducts(
                            branchId: branchId,
                            search: value.trim().isEmpty ? null : value.trim(),
                          );
                    });
                    setState(() {});
                  },
                ),
              ),
            ),

            // Category quick-access row (from API)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Categories',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111827)),
                        ),
                        GestureDetector(
                          onTap: () => widget.onNavigateTab?.call(1),
                          child: const Text('See All',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: _rose,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (catProv.loading && catProv.categories.isEmpty)
                      const SizedBox(
                          height: 54,
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: _rose, strokeWidth: 2)))
                    else if (catProv.categories.isEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _catChip(Icons.spa_outlined, 'Skincare',
                              onTap: () => widget.onNavigateTab?.call(1)),
                          _catChip(Icons.brush_outlined, 'Makeup',
                              onTap: () => widget.onNavigateTab?.call(1)),
                          _catChip(Icons.content_cut, 'Haircare',
                              onTap: () => widget.onNavigateTab?.call(1)),
                          _catChip(Icons.science_outlined, 'Fragrance',
                              onTap: () => widget.onNavigateTab?.call(1)),
                          _catChip(Icons.face_retouching_natural, 'Body',
                              onTap: () => widget.onNavigateTab?.call(1)),
                          _catChip(Icons.grid_view, 'More',
                              onTap: () => widget.onNavigateTab?.call(1)),
                        ],
                      )
                    else
                      SizedBox(
                        height: 82,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: catProv.categories.length > 6
                              ? 6
                              : catProv.categories.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 14),
                          itemBuilder: (context, i) {
                            // Show up to 5 categories + More pill
                            if (i == 5 && catProv.categories.length > 6) {
                              return _catChip(Icons.grid_view, 'More',
                                  onTap: () => widget.onNavigateTab?.call(1));
                            }
                            final cat = catProv.categories[i];
                            return _catChipFromCategory(cat);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Brands quick-access row (from API)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Brands',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF111827)),
                        ),
                        GestureDetector(
                          onTap: () => widget.onNavigateTab?.call(2),
                          child: const Text('See All', style: TextStyle(fontSize: 12, color: _rose, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (brandProv.loading && brandProv.brands.isEmpty)
                      const SizedBox(height: 54, child: Center(child: CircularProgressIndicator(color: _rose, strokeWidth: 2)))
                    else if (brandProv.brands.isEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _brandChip(Icons.verified_outlined, 'Brand A', onTap: () => widget.onNavigateTab?.call(2)),
                          _brandChip(Icons.star_outline, 'Brand B', onTap: () => widget.onNavigateTab?.call(2)),
                          _brandChip(Icons.local_offer_outlined, 'Brand C', onTap: () => widget.onNavigateTab?.call(2)),
                          _brandChip(Icons.store_outlined, 'Brand D', onTap: () => widget.onNavigateTab?.call(2)),
                          _brandChip(Icons.favorite_border, 'Brand E', onTap: () => widget.onNavigateTab?.call(2)),
                          _brandChip(Icons.grid_view, 'More', onTap: () => widget.onNavigateTab?.call(2)),
                        ],
                      )
                    else
                      SizedBox(
                        height: 82,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: brandProv.brands.length > 6 ? 6 : brandProv.brands.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 14),
                          itemBuilder: (context, i) {
                            if (i == 5 && brandProv.brands.length > 6) {
                              return _brandChip(Icons.grid_view, 'More', onTap: () => widget.onNavigateTab?.call(2));
                            }
                            final brand = brandProv.brands[i];
                            return _brandChipFromBrand(brand);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Best Sellers header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('All Products',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827))),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const CatalogScreen()));
                      },
                      child: const Text('See All',
                          style: TextStyle(
                              fontSize: 12,
                              color: _rose,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),

            // Best Sellers grid
            if (prod.loading && prod.products.isEmpty)
              const SliverToBoxAdapter(
                  child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator())))
            else if (prod.products.isEmpty)
              const SliverToBoxAdapter(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No products'))))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.72,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final p = prod.products[i];
                      final resolved = rates.resolvePrice(p.prices, currency);
                      final usdRef = rates.usdReference(resolved);
                      return _beautyProductCard(
                        context,
                        imageUrl: p.imageUrl?.isNotEmpty == true
                            ? p.imageUrl!.first
                            : null,
                        name: p.productName,
                        unit: p.unit,
                        priceText: rates.formatAmount(
                            resolved?.amount ?? 0, resolved?.currency),
                        usdRef: usdRef,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    ProductDetailScreen(productId: p.pathId)),
                          );
                        },
                      );
                    },
                    childCount:
                        prod.products.length > 6 ? 6 : prod.products.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _circleIcon(IconData icon, {bool hasBadge = false}) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF111827)),
          if (hasBadge)
            Positioned(
              right: 9,
              top: 9,
              child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                      color: Color(0xFFF43F5E), shape: BoxShape.circle)),
            ),
        ],
      ),
    );
  }

  Widget _catChip(IconData icon, String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap ?? () => widget.onNavigateTab?.call(1),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Icon(icon, color: const Color(0xFFF43F5E), size: 22),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF6B7280),
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _catChipFromCategory(dynamic cat) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CatalogScreen(
                initialCategoryId: cat.id, initialCategoryName: cat.name),
          ),
        );
      },
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            clipBehavior: Clip.antiAlias,
            child: cat.image != null && (cat.image as String).isNotEmpty
                ? Image.network(cat.image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                        _iconForCategory(cat.name),
                        color: const Color(0xFFF43F5E),
                        size: 22))
                : Icon(_iconForCategory(cat.name),
                    color: const Color(0xFFF43F5E), size: 22),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 60,
            child: Text(cat.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _brandChip(IconData icon, String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap ?? () => widget.onNavigateTab?.call(2),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Icon(icon, color: const Color(0xFFF43F5E), size: 22),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _brandChipFromBrand(dynamic brand) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CatalogScreen(initialBrandId: brand.id, initialBrandName: brand.name),
          ),
        );
      },
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            clipBehavior: Clip.antiAlias,
            child: brand.image != null && (brand.image as String).isNotEmpty
                ? Image.network(brand.image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.local_offer_outlined, color: Color(0xFFF43F5E), size: 22))
                : const Icon(Icons.local_offer_outlined, color: Color(0xFFF43F5E), size: 22),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 60,
            child: Text(brand.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280), fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _beautyProductCard(
    BuildContext context, {
    String? imageUrl,
    required String name,
    String? unit,
    required String priceText,
    String? usdRef,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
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
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: Container(
                  color: const Color(0xFFFFF1F2),
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.image,
                              size: 40, color: Colors.grey))
                      : const Icon(Icons.shopping_bag,
                          size: 40, color: Colors.grey),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111827))),
                  if (unit != null && unit.isNotEmpty)
                    Text(unit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF6B7280))),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(priceText,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFF43F5E))),
                            if (usdRef != null)
                              Text(usdRef,
                                  style: const TextStyle(
                                      fontSize: 10, color: Color(0xFF6B7280))),
                          ],
                        ),
                      ),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                            color: Color(0xFFF43F5E), shape: BoxShape.circle),
                        child: const Icon(Icons.add,
                            size: 18, color: Colors.white),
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
  }
}
