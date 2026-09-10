import 'package:flutter/material.dart';
import 'package:retail_customer/screens/products/catalog_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  static const _items = [
    {'label': 'Skincare', 'icon': Icons.spa_outlined, 'color': Color(0xFFFFE4E6)},
    {'label': 'Makeup', 'icon': Icons.brush_outlined, 'color': Color(0xFFFFEDD5)},
    {'label': 'Haircare', 'icon': Icons.content_cut, 'color': Color(0xFFFEF9C3)},
    {'label': 'Fragrance', 'icon': Icons.science_outlined, 'color': Color(0xFFE0E7FF)},
    {'label': 'Body Care', 'icon': Icons.face_retouching_natural, 'color': Color(0xFFDCFCE7)},
    {'label': 'Nails', 'icon': Icons.back_hand_outlined, 'color': Color(0xFFFCE7F3)},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F3),
      appBar: AppBar(
        title: const Text('Categories'),
        backgroundColor: const Color(0xFFFAF6F3),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.05,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
        ),
        itemCount: _items.length,
        itemBuilder: (context, i) {
          final item = _items[i];
          return GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogScreen()));
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: item['color'] as Color,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(item['icon'] as IconData, size: 32, color: const Color(0xFF111827)),
                  ),
                  const SizedBox(height: 12),
                  Text(item['label'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
                  const SizedBox(height: 2),
                  Text('Explore', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
