import 'dart:async';

import 'package:flutter/material.dart';
import 'package:retail_customer/models/category.dart';
import 'package:retail_customer/screens/products/catalog_screen.dart';
import 'package:retail_customer/services/api_service.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  final _api = ApiService();

  List<Category> _items = [];
  bool _loading = false;
  String? _error;
  int _req = 0;

  static const _rose = Color(0xFFF43F5E);

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch({String? search}) async {
    final id = ++_req;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _api.getCategories(page: 1, limit: 50, search: search);
      if (id != _req) return;
      final data = res.data;
      final body = data is Map && data['body'] != null ? data['body'] : data;
      List<dynamic> list = [];
      if (body is List) {
        list = body;
      } else if (body is Map) {
        final cand = body['categories'] ??
            body['data'] ??
            body['items'] ??
            body['results'] ??
            body['category'] ??
            body['categoriesList'];
        if (cand is List) {
          list = cand;
        } else if (body['pagination'] != null && body['data'] is List) {
          list = body['data'] as List;
        }
      }
      final parsed = list
          .whereType<Map>()
          .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (!mounted || id != _req) return;
      setState(() {
        _items = parsed;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _req) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () {
      _fetch(search: value.trim().isEmpty ? null : value.trim());
    });
  }

  IconData _iconFor(String name) {
    final l = name.toLowerCase();
    if (l.contains('skin')) return Icons.spa_outlined;
    if (l.contains('make')) return Icons.brush_outlined;
    if (l.contains('hair')) return Icons.content_cut;
    if (l.contains('fragrance') || l.contains('perfume')) return Icons.science_outlined;
    if (l.contains('body')) return Icons.face_retouching_natural;
    if (l.contains('nail')) return Icons.back_hand_outlined;
    return Icons.category_outlined;
  }

  Color _bgFor(int index) {
    const palette = [
      Color(0xFFFFE4E6),
      Color(0xFFFFEDD5),
      Color(0xFFFEF9C3),
      Color(0xFFE0E7FF),
      Color(0xFFDCFCE7),
      Color(0xFFFCE7F3),
    ];
    return palette[index % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F3),
      appBar: AppBar(
        title: const Text('Categories'),
        backgroundColor: const Color(0xFFFAF6F3),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search categories',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          _fetch(search: null);
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (v) {
                _onSearchChanged(v);
                setState(() {});
              },
            ),
          ),
          Expanded(
            child: _loading && _items.isEmpty
                ? const Center(child: CircularProgressIndicator(color: _rose))
                : _items.isEmpty
                    ? Center(
                        child: Text(
                          _error ?? 'No categories found',
                          style: const TextStyle(color: Color(0xFF6B7280)),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 1.05,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: _items.length,
                        itemBuilder: (context, i) {
                          final cat = _items[i];
                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CatalogScreen(
                                    initialCategoryId: cat.id,
                                    initialCategoryName: cat.name,
                                  ),
                                ),
                              );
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
                                      color: _bgFor(i),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: cat.image != null && cat.image!.isNotEmpty
                                        ? Image.network(cat.image!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(_iconFor(cat.name), size: 32, color: const Color(0xFF111827)))
                                        : Icon(_iconFor(cat.name), size: 32, color: const Color(0xFF111827)),
                                  ),
                                  const SizedBox(height: 12),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    child: Text(cat.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
                                  ),
                                  const SizedBox(height: 2),
                                  Text('Explore', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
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
