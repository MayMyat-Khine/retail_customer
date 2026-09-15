import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/models/country.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/screens/auth/verify_otp_screen.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  static const _rose = Color(0xFFF43F5E);
  static const _bg = Color(0xFFFAF6F3);

  @override
  void initState() {
    super.initState();
    context.read<CountryProvider>().loadCountries();
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCountryPicker() async {
    final countryProvider = context.read<CountryProvider>();
    final selected = await showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var query = '';
        return StatefulBuilder(builder: (context, setModalState) {
          final list = countryProvider.countries.where((c) {
            final t = '${c.code} ${c.dialCode}'.toLowerCase();
            return t.contains(query.toLowerCase());
          }).toList();
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
              child: SizedBox(
                height: MediaQuery.sizeOf(context).height * .7,
                child: Column(
                  children: [
                    const ListTile(title: Text('Select country code')),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        decoration: const InputDecoration(hintText: 'Search country or dial code', prefixIcon: Icon(Icons.search)),
                        onChanged: (v) => setModalState(() => query = v.trim()),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: list.isEmpty
                          ? const Center(child: Text('No countries found'))
                          : ListView.builder(
                              itemCount: list.length,
                              itemBuilder: (_, i) {
                                final c = list[i];
                                return ListTile(
                                  title: Text(c.label),
                                  trailing: c == countryProvider.selectedCountry ? const Icon(Icons.check, color: _rose) : null,
                                  onTap: () => Navigator.pop(context, c),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        });
      },
    );
    if (selected != null && mounted) context.read<CountryProvider>().selectCountry(selected);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final identifier = _identifierCtrl.text.trim();
    final auth = context.read<AuthProvider>();
    final (ok, msg) = await auth.requestForgetPassword(identifier: identifier);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: _rose));
      Navigator.push(context, MaterialPageRoute(builder: (_) => VerifyOtpScreen(identifier: identifier)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final countries = context.watch<CountryProvider>();
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(backgroundColor: _bg, title: const Text('Forget Password', style: TextStyle(fontWeight: FontWeight.w700)), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 88, width: 88,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.lock_reset, size: 44, color: _rose),
                ),
                const SizedBox(height: 16),
                const Text('Enter your phone number', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF111827))),
                const SizedBox(height: 6),
                const Text('We will send a 6-digit code to reset your password', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _identifierCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone number',
                    prefixIconConstraints: const BoxConstraints(),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 12, right: 8),
                      child: countries.isLoading
                          ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _rose))
                          : countries.countries.isEmpty
                              ? InkWell(onTap: () => context.read<CountryProvider>().loadCountries(), child: const Icon(Icons.phone, color: _rose))
                              : InkWell(
                                  onTap: _showCountryPicker,
                                  borderRadius: BorderRadius.circular(4),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [Text(countries.selectedCountry?.label ?? ''), const Icon(Icons.arrow_drop_down, size: 18)]),
                                ),
                    ),
                  ),
                  validator: (v) {
                    if (countries.selectedCountry == null) return 'Select a country code';
                    final p = v?.trim() ?? '';
                    if (p.length < 9 || p.length > 13) return 'Phone must be 9 to 13 characters';
                    return null;
                  },
                ),
                if (countries.error != null) ...[
                  const SizedBox(height: 4),
                  Text(countries.error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: _rose, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: auth.isLoading ? null : _submit,
                    child: auth.isLoading
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Send OTP', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                if (auth.error != null) ...[
                  const SizedBox(height: 12),
                  Text(auth.error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
