import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/screens/auth/login_screen.dart';
import 'package:retail_customer/screens/profile/profile_edit_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onNavigateToOrders;
  const ProfileScreen({super.key, this.onNavigateToOrders});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text('This will permanently delete your account and clear local data (cart, session).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), style: TextButton.styleFrom(foregroundColor: Colors.red), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await context.read<CartProvider>().clear();
    final ok = await context.read<AuthProvider>().deleteAccount();
    if (!ok && mounted) {
      await context.read<AuthProvider>().logout();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Local session cleared. Account may need server delete.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(bottom: Radius.circular(24))),
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: const Color(0xFFFFE4E6),
                    backgroundImage: auth.customerImage != null ? NetworkImage(auth.customerImage!) : null,
                    child: auth.customerImage == null
                        ? Text(
                            (auth.customerName ?? 'C').isNotEmpty ? (auth.customerName ?? "C")[0].toUpperCase() : 'C',
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _rose),
                          )
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Text(auth.customerName ?? 'Customer', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF111827))),
                  const SizedBox(height: 4),
                  Text(auth.phoneNumber ?? "No phone", style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                children: [
                  _menuTile(
                    icon: Icons.inventory_2_outlined,
                    title: 'My Orders',
                    subtitle: 'View your order history',
                    onTap: () {
                      if (widget.onNavigateToOrders != null) {
                        widget.onNavigateToOrders!.call();
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _menuTile(
                    icon: Icons.edit_outlined,
                    title: 'Edit Profile',
                    subtitle: 'Change your profile information',
                    onTap: () async {
                      await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                    },
                  ),
                  const SizedBox(height: 10),
                  _menuTile(
                    icon: Icons.logout,
                    title: 'Logout',
                    subtitle: 'Sign out of your account',
                    iconColor: Colors.red,
                    onTap: () async {
                      await showLogoutDialog(context, () async {
                        await context.read<CartProvider>().clear();
                        await auth.logout();
                        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({required IconData icon, required String title, required String subtitle, required VoidCallback onTap, Color? iconColor}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: iconColor ?? const Color(0xFF111827), size: 20),
        ),
        title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111827))),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFF6B7280), size: 20),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

Future<void> showLogoutDialog(BuildContext context, VoidCallback? onTapOk) async {
  showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Logout'),
      content: const Text('Are you sure you want to log out of your account?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(onPressed: onTapOk, child: const Text('Logout')),
      ],
    ),
  );
}
