import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/screens/auth/login_screen.dart';

class RegisterOtpScreen extends StatefulWidget {
  final String name;
  final String phone;
  final String password;
  final String email;
  final String region;
  const RegisterOtpScreen(
      {super.key,
      required this.name,
      required this.phone,
      required this.password,
      required this.email,
      required this.region});

  @override
  State<RegisterOtpScreen> createState() => _RegisterOtpScreenState();
}

class _RegisterOtpScreenState extends State<RegisterOtpScreen> {
  final _otpCtrl = TextEditingController();
  final _focusNode = FocusNode();
  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _focusNode.requestFocus());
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

  Future<void> _register() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter 6-digit OTP'), backgroundColor: Colors.red));
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: widget.name,
      password: widget.password,
      phone: widget.phone,
      region: widget.region,
      email: widget.email,
      otp: otp,
    );
    if (!mounted) return;
    if (ok) {
      context.read<CountryProvider>().selectRegion(auth.regionId);
      context.read<CurrencyRateProvider>().loadRates();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Registration successful'), backgroundColor: _rose));
      // Navigator.of(context).popUntil((r) => r.isFirst);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } else {
      // OTP incorrect or other failure -> clear automatically
      _clearOtp();
      // final msg = auth.error ?? 'Registration failed. Please check OTP.';
      // ScaffoldMessenger.of(context).showSnackBar(
      //     SnackBar(content: Text(msg), backgroundColor: Colors.red));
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
          width: 48,
          height: 56,
          margin: EdgeInsets.only(left: i == 0 ? 0 : 8),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: has ? _rose : Colors.grey.shade300,
                  width: has ? 1.4 : 1)),
          alignment: Alignment.center,
          child: Text(char,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827))),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
          backgroundColor: _bg,
          title: const Text('Verify Email',
              style: TextStyle(fontWeight: FontWeight.w700)),
          centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                  height: 88,
                  width: 88,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.mark_email_read_outlined,
                      size: 44, color: _rose)),
              const SizedBox(height: 16),
              const Text('Enter 6-digit code',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111827))),
              const SizedBox(height: 6),
              Text('Code sent to ${widget.email}',
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
              const SizedBox(height: 28),
              GestureDetector(
                onTap: () => _focusNode.requestFocus(),
                child: Stack(alignment: Alignment.center, children: [
                  Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: _otpCtrl,
                      focusNode: _focusNode,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6)
                      ],
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  _pinBoxes(),
                ]),
              ),
              const SizedBox(height: 8),
              TextButton(
                  onPressed: () => _focusNode.requestFocus(),
                  child: const Text('Tap to enter code',
                      style:
                          TextStyle(color: Color(0xFF6B7280), fontSize: 12))),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _rose,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16))),
                  onPressed: auth.isLoading || _otpCtrl.text.length != 6
                      ? null
                      : _register,
                  child: auth.isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Register',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: auth.isLoading
                    ? null
                    : () async {
                        // clear OTP immediately on resend click
                        _clearOtp();
                        final (ok, msg) = await context
                            .read<AuthProvider>()
                            .verifyEmail(email: widget.email);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(msg),
                              backgroundColor: ok ? _rose : Colors.red));
                          // ensure field stays cleared after resend
                          _clearOtp();
                        }
                      },
                child: const Text('Resend code',
                    style:
                        TextStyle(color: _rose, fontWeight: FontWeight.w600)),
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 8),
                Text(auth.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
