import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/screens/auth/login_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String identifier;
  final String otp;
  const ResetPasswordScreen(
      {super.key, required this.identifier, required this.otp});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String? _validatePassword(String? v) {
    if ((v?.length ?? 0) < 6) return 'Password must be at least 6 characters';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passCtrl.text != _confirmCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Passwords do not match'),
          backgroundColor: Colors.red));
      return;
    }
    if (_passCtrl.text.length < 6 || _confirmCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Password must be at least 6 characters'),
          backgroundColor: Colors.red));
      return;
    }
    final auth = context.read<AuthProvider>();
    final isEmail = widget.identifier.contains('@');
    final (ok, msg) = isEmail
        ? await auth.resetPasswordEmail(
            email: widget.identifier,
            otp: widget.otp,
            newPassword: _passCtrl.text)
        : await auth.resetPassword(
            identifier: widget.identifier,
            password: _passCtrl.text,
            otp: widget.otp);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg), backgroundColor: _rose));
      // Remove all previous stacks and go to login
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
    }
    // else {
    //   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    //   showDialog(
    //     context: context,
    //     builder: (_) => AlertDialog(
    //       title: const Text('Error'),
    //       content: Text(msg),
    //       actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
    //     ),
    //   );
    // }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
          backgroundColor: _bg,
          title: const Text('New Password',
              style: TextStyle(fontWeight: FontWeight.w700)),
          centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                    height: 88,
                    width: 88,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child:
                        const Icon(Icons.lock_outline, size: 44, color: _rose)),
                const SizedBox(height: 16),
                const Text('Create new password',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827))),
                const SizedBox(height: 6),
                const Text('Must be at least 6 characters',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure1,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(Icons.lock, color: _rose),
                    suffixIcon: IconButton(
                        icon: Icon(_obscure1
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () =>
                            setState(() => _obscure1 = !_obscure1)),
                  ),
                  validator: _validatePassword,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: _obscure2,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: const Icon(Icons.lock_outline, color: _rose),
                    suffixIcon: IconButton(
                        icon: Icon(_obscure2
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () =>
                            setState(() => _obscure2 = !_obscure2)),
                  ),
                  validator: (v) {
                    if ((v?.length ?? 0) < 6)
                      return 'Password must be at least 6 characters';
                    if (v != _passCtrl.text) return 'Passwords do not match';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _rose,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16))),
                    onPressed: auth.isLoading ? null : _submit,
                    child: auth.isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Confirm',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                if (auth.error != null) ...[
                  const SizedBox(height: 12),
                  Text(auth.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 12)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
