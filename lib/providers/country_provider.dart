import 'package:flutter/foundation.dart';
import 'package:retail_customer/models/country.dart';
import 'package:retail_customer/services/api_service.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:retail_customer/utils/formatters.dart' as fmt;
import 'package:shared_preferences/shared_preferences.dart';

class CountryProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<Country> _countries = [];
  Country? _selectedCountry;
  bool _isLoading = false;
  String? _error;
  String? _pendingRegionId;

  /// Currency persisted at login (region-filtered), used as a fallback before
  /// countries finish loading on a token-only app start.
  String? _persistedCurrency;

  List<Country> get countries => List.unmodifiable(_countries);
  Country? get selectedCountry => _selectedCountry;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get currency => _selectedCountry?.currency.isNotEmpty == true
      ? _selectedCountry!.currency
      : _persistedCurrency;

  /// Grouped amount in the selected region currency, or an explicit [code].
  String formatPrice(num amount, {String? code}) {
    final priceCurrency = (code != null && code.isNotEmpty) ? code : currency;
    return fmt.formatPrice(amount, priceCurrency);
  }

  Future<void> loadCountries() async {
    if (_isLoading || _countries.isNotEmpty) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      _persistedCurrency =
          prefs.getString(AppConstants.customerCurrencyKey);
      final response = await _api.getCountries();
      final responseData = response.data;
      final countryData = responseData is Map
          ? (responseData['data'] ??
              responseData['countries'] ??
              responseData['body'] ??
              responseData)
          : responseData;
      if (countryData is! List) throw Exception('Invalid countries response');

      _countries = countryData
          .whereType<Map>()
          .map((item) => Country.fromJson(Map<String, dynamic>.from(item)))
          .where((country) => country.id.isNotEmpty)
          .toList();
      if (_selectedCountry == null && _countries.isNotEmpty) {
        _selectedCountry = _countries.first;
      }
      final regionId =
          prefs.getString(AppConstants.customerRegionKey) ?? _pendingRegionId;
      _pendingRegionId = null;
      selectRegion(regionId);
      if (_countries.isEmpty) _error = 'No countries available';
    } catch (_) {
      _error = 'Unable to load countries';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectCountry(Country country) {
    if (_selectedCountry == country) return;
    _selectedCountry = country;
    if (country.currency.isNotEmpty) {
      SharedPreferences.getInstance().then((prefs) {
        prefs.setString(AppConstants.customerCurrencyKey, country.currency);
        _persistedCurrency = country.currency;
      });
    }
    notifyListeners();
  }

  void selectRegion(String? regionId) {
    if (regionId == null || regionId.isEmpty) return;
    if (_countries.isEmpty) {
      // Countries not loaded yet; keep the region and apply it once loaded.
      _pendingRegionId = regionId;
      if (!_isLoading) loadCountries();
      return;
    }
    for (final country in _countries) {
      if (country.id == regionId) {
        selectCountry(country);
        return;
      }
    }
  }
}
