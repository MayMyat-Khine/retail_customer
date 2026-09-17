import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/models/country.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/screens/auth/register_otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _pass = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    context.read<CountryProvider>().loadCountries();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final region = context.read<CountryProvider>().selectedCountry?.id;
    if (region == null) return;
    final email = _email.text.trim();
    final auth = context.read<AuthProvider>();
    final (ok, msg) = await auth.verifyEmail(email: email);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msg), backgroundColor: const Color(0xFFF43F5E)));
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterOtpScreen(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            password: _pass.text,
            email: email,
            region: region,
          ),
        ),
      );
    }
    // else {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //       SnackBar(content: Text(msg), backgroundColor: Colors.red));
    // }
  }

  Future<void> _showCountryPicker() async {
    final countryProvider = context.read<CountryProvider>();
    final selectedCountry = await showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final matchingCountries =
                countryProvider.countries.where((country) {
              final searchableText =
                  '${country.code} ${country.dialCode}'.toLowerCase();
              return searchableText.contains(query.toLowerCase());
            }).toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * .7,
                  child: Column(
                    children: [
                      const ListTile(title: Text('Select country code')),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          autofocus: true,
                          decoration: const InputDecoration(
                            hintText: 'Search country or dial code',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (value) =>
                              setModalState(() => query = value.trim()),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: matchingCountries.isEmpty
                            ? const Center(child: Text('No countries found'))
                            : ListView.builder(
                                itemCount: matchingCountries.length,
                                itemBuilder: (context, index) {
                                  final country = matchingCountries[index];
                                  return ListTile(
                                    title: Text(country.label),
                                    trailing: country ==
                                            countryProvider.selectedCountry
                                        ? const Icon(Icons.check)
                                        : null,
                                    onTap: () =>
                                        Navigator.pop(context, country),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (selectedCountry != null && mounted) {
      countryProvider.selectCountry(selectedCountry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final countries = context.watch<CountryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Customer Registration')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.isEmpty) return 'Email is required';
                final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                if (!emailRegex.hasMatch(s)) return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: InputDecoration(
                labelText: 'Phone',
                // `prefix` is hidden by InputDecorator while an empty field
                // is unfocused. `prefixIcon` remains visible in both states.
                prefixIconConstraints: const BoxConstraints(),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 8),
                  child: countries.isLoading
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : countries.countries.isEmpty
                          ? InkWell(
                              onTap: () => context
                                  .read<CountryProvider>()
                                  .loadCountries(),
                              child: const Icon(Icons.phone),
                            )
                          : InkWell(
                              onTap: _showCountryPicker,
                              borderRadius: BorderRadius.circular(4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(countries.selectedCountry?.label ?? ''),
                                  const Icon(Icons.arrow_drop_down),
                                ],
                              ),
                            ),
                ),
              ),
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (countries.selectedCountry == null) {
                  return 'Select a country code';
                }
                final phone = value?.trim() ?? '';
                if (phone.length < 9 || phone.length > 11) {
                  return 'Phone number must be 9 to 11 characters';
                }
                return null;
              },
            ),
            if (countries.error != null) ...[
              const SizedBox(height: 4),
              Text(
                countries.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _pass,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon:
                      Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (value) => (value?.length ?? 0) < 6
                  ? 'Password must be at least 6 characters'
                  : null,
            ),
            // if (auth.error != null) ...[
            //   const SizedBox(height: 12),
            //   Text(auth.error!,
            //       style: TextStyle(color: Theme.of(context).colorScheme.error)),
            // ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: auth.isLoading ? null : _submit,
              child: auth.isLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Verify OTP'),
            ),
          ],
        ),
      ),
    );
  }
}
