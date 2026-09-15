import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/models/country.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/screens/auth/forget_password_screen.dart';
import 'package:retail_customer/screens/auth/register_screen.dart';
import 'package:retail_customer/screens/home/main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    context.read<CountryProvider>().loadCountries();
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
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final countries = context.watch<CountryProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Icon(Icons.shopping_bag,
                      size: 72, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 12),
                  Text('Retail Customer',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  const Text('Shop products · Track orders'),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _identifierCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone number',
                      prefixIconConstraints: const BoxConstraints(),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 12, right: 8),
                        child: countries.isLoading
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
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
                                        Text(countries.selectedCountry?.label ??
                                            ''),
                                        const Icon(Icons.arrow_drop_down),
                                      ],
                                    ),
                                  ),
                      ),
                    ),
                    validator: (value) {
                      if (countries.selectedCountry == null) {
                        return 'Select a country code';
                      }
                      final phone = value?.trim() ?? '';
                      if (phone.length < 9 || phone.length > 13) {
                        return 'Phone number must be 9 to 13 characters';
                      }
                      return null;
                    },
                  ),
                  if (countries.error != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      countries.error!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: (value) => (value?.length ?? 0) < 6
                        ? 'Password must be at least 6 characters'
                        : null,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgetPasswordScreen())),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 32)),
                      child: const Text('Forget Password?', style: TextStyle(color: Color(0xFFF43F5E), fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: auth.isLoading
                          ? null
                          : () async {
                              final id = _identifierCtrl.text.trim();
                              final pw = _passwordCtrl.text;
                              if (!_formKey.currentState!.validate()) return;

                              final ok = await auth.loginWithCredentials(
                                identifier:
                                    // (countries.selectedCountry?.dialCode
                                    //             .toString() ??
                                    //         "") +
                                    id,
                                password: pw,
                                region: countries.selectedCountry?.id,
                              );
                              if (ok && context.mounted) {
                                countries.selectRegion(auth.regionId);
                                // Fetch current rates for USD conversions.
                                context
                                    .read<CurrencyRateProvider>()
                                    .loadRates();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const MainShell()),
                                );
                              }
                              // else if (!ok && context.mounted) {
                              //   showDialog<void>(
                              //     context: context,
                              //     builder: (ctx) => AlertDialog(
                              //       title: const Text('Login failed'),
                              //       content: Text(auth.error ?? 'Login failed'),
                              //       actions: [
                              //         TextButton(
                              //             onPressed: () => Navigator.pop(ctx),
                              //             child: const Text('OK'))
                              //       ],
                              //     ),
                              //   );
                              // }
                            },
                      child: const Text('Login'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RegisterScreen()),
                        );
                      },
                      child: const Text('Create Customer Account'),
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (auth.error != null) ...[
                    const SizedBox(height: 12),
                    Text(auth.error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                  // Manual token entry removed; login uses identifier/password.
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
