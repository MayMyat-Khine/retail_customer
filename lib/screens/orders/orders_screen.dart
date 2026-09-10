import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:retail_customer/main.dart';
import 'package:retail_customer/providers/order_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/screens/orders/voucher_screen.dart';
// error dialog handled in build via post frame callback

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  static const List<String> _statuses = [
    'All',
    'Pending',
    'Confirmed',
    'Preparing',
    'Ready',
    'Completed',
    'Cancelled',
  ];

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

    // Show error dialog if provider reports an error
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (prov.error != null && prov.error!.isNotEmpty) {
        if (!isShowingGlobalError) {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Error'),
              // content: Text(prov.error.toString()),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
          prov.clearError();
        }
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          onTap: (_) => _refetch(),
          tabs: _statuses.map((s) => Tab(text: s)).toList(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refetch,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search orders',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _refetch();
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(vertical: 4),
              ),
              onChanged: (value) {
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 400),
                  _refetch,
                );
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
      return const Center(child: CircularProgressIndicator());
    }
    final list = prov.byStatus(status);
    if (list.isEmpty) {
      return Center(child: Text(prov.error ?? 'No orders'));
    }
    return NotificationListener<ScrollEndNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter <= 0 &&
            prov.hasMore &&
            !prov.loading &&
            !prov.loadingMore) {
          prov.fetch(loadMore: true);
        }
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length + (prov.hasMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= list.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final o = list[i];
          DateTime? created;
          if (o.createdAt != null) created = DateTime.tryParse(o.createdAt!);
          return Card(
            child: ListTile(
              title: Text(
                'Order ${(o.id ?? "").length > 10 ? o.id!.substring(0, 10) : o.id}…',
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _statusChip(o.status),
                      const SizedBox(width: 8),
                      Text('${o.totalItems} items • '
                          '${context.watch<CountryProvider>().formatPrice(o.totalAmount)}'),
                    ],
                  ),
                  if (created != null)
                    Text(DateFormat.yMMMd().add_jm().format(created.toLocal())),
                ],
              ),
              isThreeLine: created != null,
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final full =
                    await context.read<OrderProvider>().getById(o.pathId) ?? o;
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VoucherScreen(order: full),
                    ),
                  );
                }
              },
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
    return Chip(
      label: Text(label, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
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
      case 'Pending':
        return Colors.orange;
      case 'Confirmed':
        return Colors.blue;
      case 'Preparing':
        return Colors.indigo;
      case 'Ready':
        return Colors.teal;
      case 'Completed':
        return Colors.green;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
