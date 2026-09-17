import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/screens/auth/reset_password_screen.dart';

class VerifyOtpScreen extends StatefulWidget {
  final String identifier;
  const VerifyOtpScreen({super.key, required this.identifier});

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final _otpCtrl = TextEditingController();
  final _focusNode = FocusNode();
  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void dispose() {
    _otpCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clearOtp() {
    _otpCtrl.clear();
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  Future<void> _verify() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter 6-digit PIN'), backgroundColor: Colors.red));
      return;
    }
    final auth = context.read<AuthProvider>();
    final isEmail = widget.identifier.contains('@');
    final (ok, msg) = isEmail
        ? await auth.verifyOtpEmail(email: widget.identifier, otp: otp)
        : await auth.verifyOtp(identifier: widget.identifier, otp: otp);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: _rose));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResetPasswordScreen(identifier: widget.identifier, otp: otp)));
    } else {
      _clearOtp();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
      showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Verification failed'), content: Text(msg), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))]));
    }
  }

  Widget _pinBoxes() {
    final text = _otpCtrl.text;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) {
        final char = i < text.length ? text[i] : '';
        final has = char.isNotEmpty;
        return Container(
          width: 48, height: 56,
          margin: EdgeInsets.only(left: i == 0 ? 0 : 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: has ? _rose : Colors.grey.shade300, width: has ? 1.4 : 1),
          ),
          alignment: Alignment.center,
          child: Text(char, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(backgroundColor: _bg, title: const Text('Verify OTP', style: TextStyle(fontWeight: FontWeight.w700)), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 88, width: 88, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.mark_email_read_outlined, size: 44, color: _rose)),
              const SizedBox(height: 16),
              const Text('Enter 6-digit code', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
              const SizedBox(height: 6),
              Text('Code sent to ${widget.identifier}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
              const SizedBox(height: 28),
              // Pinput 6 digits only
              GestureDetector(
                onTap: () => _focusNode.requestFocus(),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Invisible field drives the boxes
                    Opacity(
                      opacity: 0,
                      child: TextField(
                        controller: _otpCtrl,
                        focusNode: _focusNode,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        autofocus: true,
                        onChanged: (_) {
                          setState(() {});
                          if (_otpCtrl.text.length == 6) {
                            Future.delayed(const Duration(milliseconds: 250), () {
                              if (mounted && _otpCtrl.text.length == 6 && !auth.isLoading) _verify();
                            });
                          }
                        },
                      ),
                    ),
                    _pinBoxes(),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _focusNode.requestFocus(),
                child: const Text('Tap to enter code', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: _rose, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: auth.isLoading || _otpCtrl.text.length != 6 ? null : _verify,
                  child: auth.isLoading
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Verify', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: auth.isLoading
                    ? null
                    : () async {
                        _clearOtp();
                        final isEmail = widget.identifier.contains('@');
                        final (ok, msg) = isEmail
                            ? await context.read<AuthProvider>().verifyEmail(email: widget.identifier, purpose: 'FORGET_PASSWORD')
                            : await context.read<AuthProvider>().requestForgetPassword(identifier: widget.identifier);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: ok ? _rose : Colors.red));
                          _clearOtp();
                        }
                      },
                child: const Text('Resend code', style: TextStyle(color: _rose, fontWeight: FontWeight.w600)),
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 8),
                Text(auth.error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
