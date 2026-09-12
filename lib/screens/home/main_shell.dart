import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/brand_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/providers/category_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/screens/home/home_screen.dart';
import 'package:retail_customer/screens/products/brands_screen.dart';
import 'package:retail_customer/screens/products/categories_screen.dart';
import 'package:retail_customer/screens/cart/cart_screen.dart';
import 'package:retail_customer/screens/orders/orders_screen.dart';
import 'package:retail_customer/screens/profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<CountryProvider>().loadCountries();
      context.read<CurrencyRateProvider>().loadRates();
      context.read<ProductProvider>().fetchProducts();
      context.read<CategoryProvider>().fetchCategories();
      context.read<BrandProvider>().fetchBrands();
    });
  }

  void _onTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().items.length;

    final pages = [
      HomeScreen(onNavigateTab: _onTab),
      const CategoriesScreen(),
      const BrandsScreen(),
      const CartScreen(),
      const OrdersScreen(),
      ProfileScreen(onNavigateToOrders: () => _onTab(4)),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(0, Icons.home, Icons.home, 'Home'),
                _navItem(1, Icons.grid_view_outlined, Icons.grid_view, 'Categories'),
                _navItem(2, Icons.local_offer_outlined, Icons.local_offer, 'Brands'),
                _navItemWithBadge(3, Icons.shopping_bag_outlined, Icons.shopping_bag, 'Cart', cartCount),
                _navItem(4, Icons.inventory_2_outlined, Icons.inventory_2, 'Orders'),
                _navItem(5, Icons.person_outline, Icons.person, 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData outline, IconData filled, String label) {
    final active = _index == idx;
    const rose = Color(0xFFF43F5E);
    return GestureDetector(
      onTap: () => _onTab(idx),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(active ? filled : outline, color: active ? rose : const Color(0xFF6B7280), size: 24),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? rose : const Color(0xFF6B7280))),
        ],
      ),
    );
  }

  Widget _navItemWithBadge(int idx, IconData outline, IconData filled, String label, int count) {
    final active = _index == idx;
    const rose = Color(0xFFF43F5E);
    return GestureDetector(
      onTap: () => _onTab(idx),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(active ? filled : outline, color: active ? rose : const Color(0xFF6B7280), size: 24),
              if (count > 0)
                Positioned(
                  right: -6,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: const BoxDecoration(color: rose, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? rose : const Color(0xFF6B7280))),
        ],
      ),
    );
  }
}
