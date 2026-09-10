import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/screens/auth/login_screen.dart';
import 'package:retail_customer/screens/profile/profile_edit_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This will permanently delete your account and clear local data (cart, session).',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    await context.read<CartProvider>().clear();
    final ok = await context.read<AuthProvider>().deleteAccount();
    if (!ok && mounted) {
      // still logout locally if API fails
      await context.read<AuthProvider>().logout();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Local session cleared. Account may need server delete.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 28,
                backgroundImage: auth.customerImage != null
                    ? NetworkImage(auth.customerImage!)
                    : null,
                child: auth.customerImage == null
                    ? Text(
                        (auth.customerName ?? 'C').isNotEmpty
                            ? (auth.customerName ?? "C")[0].toUpperCase()
                            : 'C',
                        style: const TextStyle(fontSize: 22),
                      )
                    : null,
              ),
              title: Text(auth.customerName ?? 'Customer',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(auth.phoneNumber ?? "No phone"),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.edit),
            title: const Text('Edit Profile'),
            subtitle: const Text('Change your profile information'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => const EditProfileScreen(),
                ),
              );

              if (updated == true && mounted) {
                // await context.read<AuthProvider>().loadSession();
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () async {
              await showLogoutDialog(context, () async {
                await context.read<CartProvider>().clear();
                await auth.logout();
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                  (route) => false,
                );
              });
            },
          ),
          // ListTile(
          //   leading: const Icon(Icons.delete_forever, color: Colors.red),
          //   title: const Text('Delete Account',
          //       style: TextStyle(color: Colors.red)),
          //   onTap: _deleteAccount,
          // ),
        ],
      ),
    );
  }
}

Future<void> showLogoutDialog(
    BuildContext context, VoidCallback? onTapOk) async {
  showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Logout'),
      content: const Text(
        'Are you sure you want to log out of your account?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: onTapOk,
          child: const Text('Logout'),
        ),
      ],
    ),
  );
}
