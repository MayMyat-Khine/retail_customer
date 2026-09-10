import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:retail_customer/main.dart';
import 'package:retail_customer/providers/order_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/screens/orders/voucher_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  static const List<String> _statuses = ['All', 'Pending', 'Confirmed', 'Preparing', 'Ready', 'Completed', 'Cancelled'];
  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _statuses.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refetch());
  }

  void _refetch() {
    final status = _statuses[_tabs.index];
    final branchId = context.read<BranchProvider>().activeBranchId;
    final search = _searchCtrl.text.trim();
    context.read<OrderProvider>().fetch(
          branchId: branchId,
          search: search.isEmpty ? null : search,
          status: status == 'All' ? null : status,
        );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<OrderProvider>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (prov.error != null && prov.error!.isNotEmpty) {
        if (!isShowingGlobalError) {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Error'),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
            ),
          );
          prov.clearError();
        }
      }
    });

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('My Orders', style: TextStyle(fontWeight: FontWeight.w700)),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          onTap: (_) => _refetch(),
          labelColor: _rose,
          unselectedLabelColor: const Color(0xFF6B7280),
          indicatorColor: _rose,
          indicatorWeight: 2.5,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: _statuses.map((s) => Tab(text: s)).toList(),
        ),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _refetch)],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search orders',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () { _searchCtrl.clear(); _refetch(); })
                    : null,
              ),
              onChanged: (value) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), _refetch);
              },
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: _statuses.map((s) => _list(prov, s)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(OrderProvider prov, String status) {
    if (prov.loading && prov.orders.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _rose));
    }
    final list = prov.byStatus(status);
    if (list.isEmpty) {
      return Center(child: Text(prov.error ?? 'No orders', style: const TextStyle(color: Color(0xFF6B7280))));
    }
    return NotificationListener<ScrollEndNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter <= 0 && prov.hasMore && !prov.loading && !prov.loadingMore) {
          prov.fetch(loadMore: true);
        }
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: list.length + (prov.hasMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= list.length) {
            return const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator(color: _rose)));
          }
          final o = list[i];
          DateTime? created;
          if (o.createdAt != null) created = DateTime.tryParse(o.createdAt!);
          final totalText = context.watch<CountryProvider>().formatPrice(o.totalAmount);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () async {
                final full = await context.read<OrderProvider>().getById(o.pathId) ?? o;
                if (context.mounted) {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => VoucherScreen(order: full)));
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Order ${(o.id ?? "").length > 10 ? o.id!.substring(0, 10) : o.id}…', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF111827)))),
                        _statusChip(o.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('${o.totalItems} items', style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                        if (created != null) ...[
                          const Text(' • ', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                          Text(DateFormat.yMMMd().format(created.toLocal()), style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                        ],
                        const Spacer(),
                        const Icon(Icons.chevron_right, size: 18, color: Color(0xFF6B7280)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(totalText, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _rose)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statusChip(String? status) {
    final s = (status ?? '').trim();
    final label = _canonicalStatus(s);
    final color = _statusColor(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }

  String _canonicalStatus(String s) {
    final lower = s.toLowerCase();
    if (lower.contains('pend')) return 'Pending';
    if (lower.contains('confirm')) return 'Confirmed';
    if (lower.contains('prepar')) return 'Preparing';
    if (lower.contains('ready')) return 'Ready';
    if (lower.contains('complete')) return 'Completed';
    if (lower.contains('cancel')) return 'Cancelled';
    return s.isNotEmpty ? s[0].toUpperCase() + s.substring(1) : 'Unknown';
  }

  Color _statusColor(String canonical) {
    switch (canonical) {
      case 'Pending': return Colors.orange;
      case 'Confirmed': return Colors.blue;
      case 'Preparing': return Colors.indigo;
      case 'Ready': return Colors.teal;
      case 'Completed': return Colors.green;
      case 'Cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }
}
