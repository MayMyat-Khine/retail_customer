import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:retail_customer/models/customer.dart';
import 'package:retail_customer/services/api_service.dart';
import 'package:retail_customer/utils/api_endpoints.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:retail_customer/utils/navigation.dart';
import 'package:retail_customer/screens/auth/login_screen.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  bool isAuthenticated = false;
  bool isLoading = false;
  String? token;
  String? refreshToken;
  String? customerId;
  String? customerName;

  String? phoneNumber;
  String? customerImage;
  String? regionId;
  String? error;

  AuthProvider() {
    _api.onUnauthorized = () async {
      // Clear entire SharedPreferences and local session state,
      // then navigate to LoginScreen clearing the navigation stack.
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      token = null;
      refreshToken = null;
      customerId = null;
      customerName = null;
      phoneNumber = null;
      customerImage = null;
      regionId = null;
      isAuthenticated = false;
      notifyListeners();
      // Reset navigation to login screen (clear stack)
      try {
        final nav = navigatorKey;
        if (nav.currentState != null) {
          nav.currentState!.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (r) => false,
          );
        }
      } catch (_) {}
    };
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(AppConstants.tokenKey);
    refreshToken = prefs.getString(AppConstants.refreshTokenKey);
    customerId = prefs.getString(AppConstants.customerIdKey);
    customerName = prefs.getString(AppConstants.customerNameKey);
    phoneNumber = prefs.getString(AppConstants.customerPhoneKey);
    customerImage = prefs.getString(AppConstants.customerImageKey);
    regionId = prefs.getString(AppConstants.customerRegionKey);
    if (token != null && token!.isNotEmpty) {
      isAuthenticated = true;
    }
    notifyListeners();
  }

  Customer _customerFromAuthResponse(dynamic data) {
    if (data is! Map) {
      throw Exception('Invalid server response');
    }

    final body = data['body'];

    if (body is! Map) {
      throw Exception('Invalid customer data in server response');
    }

    return Customer.fromJson(
      Map<String, dynamic>.from(body),
    );
  }

  String? _accessTokenFromResponse(dynamic data) {
    if (data is! Map) return null;

    final token = data['token']?.toString();

    if (token == null || token.isEmpty) {
      return null;
    }

    return token;
  }

  String? _refreshTokenFromResponse(dynamic data) {
    if (data is! Map) return null;

    final token = data['refresh_token']?.toString();

    if (token == null || token.isEmpty) {
      return null;
    }

    return token;
  }

  String _dioErrorMessage(DioException e) {
    final responseData = e.response?.data;

    if (responseData is Map) {
      return responseData['message']?.toString() ??
          responseData['error']?.toString() ??
          'Request failed';
    }

    return e.message ?? 'Request failed';
  }

  Future<void> _saveSession(
      Customer c, String tok, String? refreshToken) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(AppConstants.tokenKey, tok);

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await prefs.setString(
        AppConstants.refreshTokenKey,
        refreshToken,
      );
    }

    final id = c.pathId;
    if (id.isNotEmpty) {
      await prefs.setString(AppConstants.customerIdKey, id);
    }
    await prefs.setString(AppConstants.customerNameKey, c.name);
    if (c.phoneNumber != null) {
      await prefs.setString(AppConstants.customerPhoneKey, c.phoneNumber!);
    }
    if (c.image != null && c.image!.isNotEmpty) {
      await prefs.setString(AppConstants.customerImageKey, c.image!);
    } else {
      await prefs.remove(AppConstants.customerImageKey);
    }
    if (c.regionId != null && c.regionId!.isNotEmpty) {
      await prefs.setString(AppConstants.customerRegionKey, c.regionId!);
    }

    token = tok;
    customerId = id.isNotEmpty ? id : customerId;
    customerName = c.name;
    phoneNumber = c.phoneNumber;
    customerImage = c.image;
    regionId = c.regionId;
    isAuthenticated = true;
  }

  Future<void> _clearLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.refreshTokenKey);
    await prefs.remove(AppConstants.customerIdKey);
    await prefs.remove(AppConstants.customerNameKey);
    await prefs.remove(AppConstants.customerPhoneKey);
    await prefs.remove(AppConstants.customerImageKey);
    await prefs.remove(AppConstants.customerRegionKey);
    token = null;
    refreshToken = null;
    customerId = null;
    customerName = null;
    phoneNumber = null;
    customerImage = null;
    regionId = null;
    isAuthenticated = false;
  }

  Future<(bool, String)> verifyEmail(
      {required String email, String purpose = 'REGISTER'}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final payload = {'email': email, 'purpose': purpose};
      final res = await _api.verifyEmail(payload);
      final data = res.data;
      String msg = 'Verification email sent';
      bool ok = true;
      if (data is Map) {
        msg = data['message']?.toString() ?? msg;
        if (data['success'] == false) ok = false;
        if (data['error'] != null) ok = false;
      }
      if (res.statusCode != null &&
          res.statusCode! >= 200 &&
          res.statusCode! < 300) ok = true;
      // treat explicit false as failure
      if (data is Map && data['success'] == false) ok = false;
      return (ok, msg);
    } on DioException catch (e) {
      final msg = _dioErrorMessage(e);
      error = msg;
      return (false, msg);
    } catch (e) {
      error = e.toString();
      return (false, error!);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// POST /api/customer — registration returns token
  Future<bool> register({
    required String name,
    required String password,
    String? phone,
    String? region,
    String? email,
    String? otp,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final payload = {
        'name': name,
        'password': password,
        'purpose': "REGISTER",
        if (phone != null && phone.isNotEmpty) 'phone_number': phone,
        if (region != null && region.isNotEmpty) 'region': region,
        if (email != null && email.isNotEmpty) 'email': email,
        if (otp != null && otp.isNotEmpty) 'otp': otp,
      };
      print(payload);
      final res = await _api.registerCustomer(payload);
      final data = res.data;
      final customer = _customerFromAuthResponse(data);
      final accessToken = _accessTokenFromResponse(data);
      final refreshToken = _refreshTokenFromResponse(data);

      if (accessToken == null) {
        error = 'Registration succeeded but no token returned';
        return false;
      }
      await _saveSession(
        customer,
        accessToken,
        refreshToken,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      error = _dioErrorMessage(e);
      return false;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loginWithCredentials({
    required String identifier,
    required String password,
    String? region,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _api.dio.post(
        ApiEndpoints.login,
        data: {
          'password': password,
          'phone_number': identifier,
          "region": region
        },
      );

      final data = res.data;

      final customer = _customerFromAuthResponse(data);
      final accessToken = _accessTokenFromResponse(data);
      final refreshToken = _refreshTokenFromResponse(data);

      if (accessToken == null) {
        error = 'Login succeeded but no token returned';
        return false;
      }

      await _saveSession(
        customer,
        accessToken,
        refreshToken,
      );

      return true;
    } on DioException catch (e) {
      error = _dioErrorMessage(e);
      return false;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Manual token (when login endpoint is missing)
  Future<void> setTokenManually(String tok,
      {String? refreshTok, String? id, String? name}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.tokenKey, tok);
    if (refreshTok != null && refreshTok.isNotEmpty) {
      await prefs.setString(AppConstants.refreshTokenKey, refreshTok);
    }
    if (id != null) await prefs.setString(AppConstants.customerIdKey, id);
    if (name != null) {
      await prefs.setString(AppConstants.customerDisplayNameKey, name);
    }
    token = tok;
    refreshToken = refreshTok ?? refreshToken;
    customerId = id ?? customerId;
    isAuthenticated = true;
    notifyListeners();
  }

  // Future<void> updateLocalProfile({
  //   String? name,
  //   String? display,
  //   String? phone,
  // }) async {
  //   final prefs = await SharedPreferences.getInstance();
  //   if (name != null) {
  //     customerName = name;
  //     await prefs.setString(AppConstants.customerNameKey, name);
  //   }

  //   if (phone != null) {
  //     phoneNumber = phone;
  //     await prefs.setString(AppConstants.customerPhoneKey, phone);
  //   }
  //   notifyListeners();
  // }

  // Future<bool> updateProfile({
  //   required String name,
  //   String? phone,
  // }) async {
  //   if (customerId == null) {
  //     error = 'No customer id';
  //     notifyListeners();
  //     return false;
  //   }
  //   isLoading = true;
  //   error = null;
  //   notifyListeners();
  //   try {
  //     await _api.updateCustomerProfile(customerId!, {
  //       'name': name,
  //       if (phone != null) 'phone_number': phone,
  //     });
  //     await updateLocalProfile(name: name, phone: phone);
  //     isLoading = false;
  //     notifyListeners();
  //     return true;
  //   } catch (e) {
  //     error = e.toString();
  //     isLoading = false;
  //     notifyListeners();
  //     return false;
  //   }
  // }

  Future<bool> deleteAccount() async {
    if (customerId == null) return false;
    isLoading = true;
    notifyListeners();
    try {
      await _api.deleteCustomerAccount(customerId!);
      await _clearLocalSession();
      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _clearLocalSession();
    notifyListeners();
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  // ========== FORGET PASSWORD FLOW ==========

  Future<(bool, String)> requestForgetPassword(
      {required String identifier}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final payload = {
        'phone_number': identifier,
        'phone': identifier,
        'identifier': identifier,
        'mobile': identifier,
      };
      final res = await _api.forgetPassword(payload);
      final data = res.data;
      final msg = data is Map
          ? (data['message']?.toString() ?? 'OTP sent')
          : 'OTP sent';
      return (true, msg);
    } on DioException catch (e) {
      final msg = _dioErrorMessage(e);
      error = msg;
      return (false, msg);
    } catch (e) {
      error = e.toString();
      return (false, error!);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<(bool, String)> verifyOtp(
      {required String identifier, required String otp}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final payload = {
        'phone_number': identifier,
        'phone': identifier,
        'identifier': identifier,
        'otp': otp,
        'pin': otp,
        'code': otp,
      };
      final res = await _api.verifyPassword(payload);
      final data = res.data;
      // backend may return {success: true} or {verified: true} or boolean true
      bool ok = false;
      String msg = 'Verified';
      if (data is Map) {
        if (data['success'] == true ||
            data['verified'] == true ||
            data['data'] == true) ok = true;
        if (data['body'] == true) ok = true;
        if (data['message']?.toString().toLowerCase().contains('success') ==
            true) ok = true;
        if (data['status'] == true) ok = true;
        // if no explicit flag but status 200, treat as success
        if (!ok && (data['message'] != null || data.containsKey('token')))
          ok = true;
        msg = data['message']?.toString() ?? msg;
        // if API returns false explicitly
        if (data['success'] == false || data['verified'] == false) ok = false;
      } else if (data == true) {
        ok = true;
      }
      // fallback: HTTP 200 without error is success
      if (res.statusCode != null &&
          res.statusCode! >= 200 &&
          res.statusCode! < 300) {
        // if we couldn't determine, assume true unless explicit false
        if (data is Map &&
            (data['success'] == false || data['verified'] == false)) {
          ok = false;
        } else {
          ok = true;
        }
      }
      return (ok, msg);
    } on DioException catch (e) {
      final msg = _dioErrorMessage(e);
      error = msg;
      return (false, msg);
    } catch (e) {
      error = e.toString();
      return (false, error!);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<(bool, String)> resetPassword(
      {required String identifier,
      required String password,
      String? otp}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final payload = {
        'phone_number': identifier,
        'phone': identifier,
        'identifier': identifier,
        'password': password,
        'new_password': password,
        'newPassword': password,
        if (otp != null) 'otp': otp,
        if (otp != null) 'pin': otp,
        if (otp != null) 'code': otp,
      };
      final res = await _api.resetPassword(payload);
      final data = res.data;
      String msg = 'Password reset successful';
      if (data is Map) {
        msg = data['message']?.toString() ?? msg;
      }
      return (true, msg);
    } on DioException catch (e) {
      final msg = _dioErrorMessage(e);
      error = msg;
      return (false, msg);
    } catch (e) {
      error = e.toString();
      return (false, error!);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ========== NEW FORGET PASSWORD EMAIL FLOW (kebab endpoints) ==========

  Future<(bool, String)> verifyOtpEmail(
      {required String email, required String otp}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final payload = {
        'email': email,
        'otp': otp,
        'purpose': "FORGET_PASSWORD"
      };
      final res = await _api.verifyOtp(payload);
      final data = res.data;
      bool ok = false;
      String msg = 'Verified';
      if (data is Map) {
        if (data['success'] == true ||
            data['verified'] == true ||
            data['data'] == true) ok = true;
        if (data['body'] == true) ok = true;
        if (data['message']?.toString().toLowerCase().contains('success') ==
            true) ok = true;
        if (data['status'] == true) ok = true;
        if (!ok && (data['message'] != null || data.containsKey('token')))
          ok = true;
        msg = data['message']?.toString() ?? msg;
        if (data['success'] == false || data['verified'] == false) ok = false;
      } else if (data == true) {
        ok = true;
      }
      if (res.statusCode != null &&
          res.statusCode! >= 200 &&
          res.statusCode! < 300) {
        if (data is Map &&
            (data['success'] == false || data['verified'] == false)) {
          ok = false;
        } else {
          ok = true;
        }
      }
      return (ok, msg);
    } on DioException catch (e) {
      final msg = _dioErrorMessage(e);
      error = msg;
      return (false, msg);
    } catch (e) {
      error = e.toString();
      return (false, error!);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<(bool, String)> resetPasswordEmail(
      {required String email,
      required String otp,
      required String newPassword}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final payload = {
        'email': email,
        'otp': otp,
        'pin': otp,
        'code': otp,
        'new_password': newPassword,
        'newPassword': newPassword,
        'password': newPassword,
        'confirm_password': newPassword,
      };
      final res = await _api.resetPasswordKebab(payload);
      final data = res.data;
      String msg = 'Password reset successful';
      bool ok = true;
      if (data is Map) {
        msg = data['message']?.toString() ?? msg;
        if (data['success'] == false) ok = false;
      }
      if (res.statusCode != null && res.statusCode! >= 400) ok = false;
      return (ok, msg);
    } on DioException catch (e) {
      final msg = _dioErrorMessage(e);
      error = msg;
      return (false, msg);
    } catch (e) {
      error = e.toString();
      return (false, error!);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
