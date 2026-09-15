import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/branch_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/currency_rate_provider.dart';
import 'package:retail_customer/providers/brand_provider.dart';
import 'package:retail_customer/providers/category_provider.dart';
import 'package:retail_customer/providers/order_provider.dart';
import 'package:retail_customer/providers/product_provider.dart';
import 'package:retail_customer/providers/profile_provider.dart';
import 'package:retail_customer/screens/auth/login_screen.dart';
import 'package:retail_customer/screens/home/main_shell.dart';
import 'package:retail_customer/services/api_service.dart';
import 'package:retail_customer/utils/theme.dart';
import 'package:retail_customer/utils/navigation.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final api = ApiService();
bool isShowingGlobalError = false;
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RetailCustomerApp());

  api.onGlobalError = (
      {required String title,
      required String message,
      VoidCallback? onTapFunc}) {
    if (isShowingGlobalError) return;
    final context = navigatorKey.currentState?.overlay?.context;

    if (context == null) return;

    isShowingGlobalError = true;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (onTapFunc != null) {
                onTapFunc();
              }
              // Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
              //   MaterialPageRoute(
              //     builder: (_) => const MainShell(),
              //   ),
              //   (route) => false,
              // );
            },
            child: const Text('OK'),
          ),
        ],
      ),
    ).whenComplete(() {
      isShowingGlobalError = false;
    });
  };
}

class RetailCustomerApp extends StatelessWidget {
  const RetailCustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(
            create: (_) => CountryProvider()..loadCountries()),
        ChangeNotifierProvider(create: (_) => CurrencyRateProvider()),
        ChangeNotifierProvider(create: (_) => BranchProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => BrandProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()..load()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider())
      ],
      child: MaterialApp(
        title: 'Retail Customer',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _Gate(),
      ),
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    ApiService apiService = ApiService();

    apiService.onUnauthorized = () {
      context.read<AuthProvider>().logout();
    };
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (auth.isAuthenticated) return const MainShell();
        return const LoginScreen();
      },
    );
  }
}
