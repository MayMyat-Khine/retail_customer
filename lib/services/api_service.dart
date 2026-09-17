import 'package:dio/dio.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/utils/api_endpoints.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() => _instance;

  late final Dio dio;

  // Called when authentication/session is no longer valid.
  VoidCallback? onUnauthorized;

  // Called for global API errors.
  GlobalApiErrorCallback? onGlobalError;

  ApiService._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final isPublicAuthEndpoint = options.path == ApiEndpoints.login ||
              options.path == ApiEndpoints.countries ||
              options.path.contains('forgetPassword') ||
              options.path.contains('verifyPassword') ||
              options.path.contains('resetPassword') ||
              options.path.contains('verify-email') ||
              options.path.contains('verify-otp') ||
              options.path.contains('reset-password') ||
              options.path.contains('verifyEmail') ||
              (options.path == ApiEndpoints.customer &&
                  options.method != "PATCH");

          if (isPublicAuthEndpoint) {
            options.headers.remove('Authorization');
            return handler.next(options);
          }

          final prefs = await SharedPreferences.getInstance();

          final token = prefs.getString(
            AppConstants.tokenKey,
          );
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          if (token == null) {
            throw Exception("Token is requried");
          }

          return handler.next(options);
        },
        onError: (error, handler) async {
          await _handleDioError(error);

          return handler.next(error);
        },
      ),
    );
  }

  Future<void> _handleDioError(DioException error) async {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;

    final message = _extractMessage(data);

    // --------------------------------------------------
    // 1. NETWORK / CONNECTION ERRORS
    // --------------------------------------------------
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        _showGlobalError(
          'Connection Timeout',
          'Unable to connect to the server. Please try again.',
        );
        return;

      case DioExceptionType.sendTimeout:
        _showGlobalError(
          'Request Timeout',
          'The request took too long to send. Please try again.',
        );
        return;

      case DioExceptionType.receiveTimeout:
        _showGlobalError(
          'Request Timeout',
          'The server took too long to respond. Please try again.',
        );
        return;

      case DioExceptionType.connectionError:
        _showGlobalError(
          'Connection Error',
          'Unable to connect to the server. Please check your internet connection.',
        );
        return;

      case DioExceptionType.badCertificate:
        _showGlobalError(
          'Secure Connection Error',
          'A secure connection to the server could not be established.',
        );
        return;

      case DioExceptionType.cancel:
        // Usually don't show anything for cancelled requests.
        return;

      default:
        break;
    }

    // --------------------------------------------------
    // 2. HTTP STATUS ERRORS
    // --------------------------------------------------

    // 401 = Unauthorized / expired authentication
    if (statusCode == 401) {
      final isExpired = _isTokenExpired(data);

      if (isExpired) {
        await _handleSessionExpired();

        _showGlobalError(
          'Session Expired',
          message.isNotEmpty
              ? message
              : 'Your session has expired. Please login again.',
        );
      } else {
        _showGlobalError(
          'Unauthorized',
          message.isNotEmpty
              ? message
              : 'You are not authorized to perform this action.',
          onTapFunc: () => onUnauthorized?.call(),
        );
      }

      return;
    }

    // 403 = Permission denied
    if (statusCode == 403) {
      _showGlobalError(
        'Permission Denied',
        message.isNotEmpty
            ? message
            : 'You do not have permission to perform this action.',
      );

      return;
    }

    // 400 = Bad request
    if (statusCode == 400) {
      _showGlobalError(
        'Invalid Request',
        message.isNotEmpty ? message : 'The request could not be processed.',
      );

      return;
    }

    // 404 = Not found
    if (statusCode == 404) {
      _showGlobalError(
        'Not Found',
        message.isNotEmpty
            ? message
            : 'The requested resource could not be found.',
      );

      return;
    }

    // 409 = Conflict
    if (statusCode == 409) {
      _showGlobalError(
        'Conflict',
        message.isNotEmpty
            ? message
            : 'The request conflicts with the current data.',
      );

      return;
    }

    // 422 = Validation error
    if (statusCode == 422) {
      _showGlobalError(
        'Validation Error',
        message.isNotEmpty ? message : 'Some of the provided data is invalid.',
      );

      return;
    }

    // 429 = Too many requests
    if (statusCode == 429) {
      _showGlobalError(
        'Too Many Requests',
        message.isNotEmpty
            ? message
            : 'Too many requests. Please try again later.',
      );

      return;
    }

    // 5xx = Server errors
    if (statusCode != null && statusCode >= 500) {
      _showGlobalError(
        'Server Error',
        message.isNotEmpty
            ? message
            : 'Something went wrong on the server. Please try again later.',
      );

      return;
    }

    // --------------------------------------------------
    // 3. UNKNOWN DIO ERROR
    // --------------------------------------------------

    if (message.isNotEmpty) {
      _showGlobalError('Request Failed', message);
    } else {
      _showGlobalError(
        'Request Failed',
        'Something went wrong. Please try again.',
      );
    }
  }

  String _extractMessage(dynamic data) {
    if (data == null) {
      return '';
    }

    if (data is Map) {
      return data['message']?.toString() ??
          data['error']?.toString() ??
          data['detail']?.toString() ??
          '';
    }

    if (data is String) {
      return data;
    }

    return '';
  }

  bool _isTokenExpired(dynamic data) {
    final message = _extractMessage(data).toLowerCase();

    return message.contains('jwt expired') ||
        message.contains('token expired') ||
        message.contains('session expired') ||
        message.contains('authentication expired') ||
        message.contains('expired token') ||
        message.contains('token has expired');
  }

  Future<void> _handleSessionExpired() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.refreshTokenKey);
    await prefs.remove(AppConstants.cachedProductsKey);
    await prefs.remove(AppConstants.activeBranchKey);
    await prefs.remove(AppConstants.cartKey);
    await prefs.remove(AppConstants.customerDisplayNameKey);
    await prefs.remove(AppConstants.customerIdKey);
    await prefs.remove(AppConstants.customerNameKey);
    await prefs.remove(AppConstants.customerPhoneKey);
    await prefs.remove(AppConstants.customerImageKey);

    onUnauthorized?.call();
  }

  void _showGlobalError(String title, String message,
      {VoidCallback? onTapFunc}) {
    onGlobalError?.call(title: title, message: message, onTapFunc: onTapFunc);
  }

  // ========== CUSTOMER ==========

  Future<Response> registerCustomer(
    Map<String, dynamic> data,
  ) =>
      dio.post(
        ApiEndpoints.customer,
        data: data,
      );

  Future<Response> getCountries() => dio.get(ApiEndpoints.countries);

  // ========== CURRENCY RATES ==========

  Future<Response> getCurrencyRates() => dio.get(ApiEndpoints.currencyRates);

  Future<Response> getCustomerProfile(String id) async {
    try {
      return await dio.get(
        ApiEndpoints.customerById(id),
      );
    } catch (_) {
      return dio.get(
        ApiEndpoints.userById(id),
      );
    }
  }

  Future<Response> updateCustomerProfileMultipart(
    FormData data,
  ) {
    return dio.patch(
      ApiEndpoints.customer,
      data: data,
      options: Options(
        contentType: Headers.multipartFormDataContentType,
      ),
    );
  }

  Future<Response> deleteCustomerAccount(String id) async {
    try {
      return await dio.delete(
        ApiEndpoints.customerById(id),
      );
    } catch (_) {
      return dio.delete(
        ApiEndpoints.userById(id),
      );
    }
  }

  // ========== BRANCH ==========

  Future<Response> getBranches() => dio.get(ApiEndpoints.branches);

  // ========== CATEGORY ==========

  Future<Response> getCategories({
    int page = 1,
    int limit = 50,
    String? search,
  }) =>
      dio.get(
        ApiEndpoints.categoriesWithPagination(page, limit, search: search),
      );

  // ========== BRAND ==========

  Future<Response> getBrands({
    int page = 1,
    int limit = 50,
    String? search,
  }) =>
      dio.get(
        ApiEndpoints.brandsWithPagination(page, limit, search: search),
      );

  // ========== PRODUCT ==========

  Future<Response> getProductsByBranch(
    String branchId,
    String? search, {
    int page = 1,
    int limit = 20,
    String? categoryId,
    String? brandId,
  }) =>
      dio.get(ApiEndpoints.productshWithPaginationFilter(
        branchId,
        page,
        limit,
        search: search,
        categoryId: categoryId,
        brandId: brandId,
      ));

  Future<Response> getProductById(String bid, String pid) => dio.get(
        ApiEndpoints.productById(bid, pid),
      );

  // ========== ORDER ==========

  Future<Response> createOrder(
    Map<String, dynamic> data,
  ) =>
      dio.post(
        ApiEndpoints.order,
        data: data,
      );

  Future<Response> getOrders({
    int page = 1,
    int limit = 6,
    String? branchId,
    String? search,
    String? status,
  }) {
    final Map<String, dynamic> qp = {
      'page': page,
      'limit': limit,
    };
    if (branchId != null && branchId.isNotEmpty) qp['branchId'] = branchId;
    if (search != null && search.isNotEmpty) qp['search'] = search;
    if (status != null && status.isNotEmpty) qp['status'] = status;
    print("Order api ${qp}");
    return dio.get(
      ApiEndpoints.orders,
      queryParameters: qp,
    );
  }

  Future<Response> getOrderById(String id) => dio.get(
        ApiEndpoints.orderById(id),
      );

  // ========== FORGET PASSWORD (OTP) ==========

  Future<Response> forgetPassword(Map<String, dynamic> data) async {
    try {
      return await dio.post(ApiEndpoints.forgetPassword, data: data);
    } catch (e) {
      // fallback to alt path without /api/v1
      if (e is DioException && e.response?.statusCode == 404) {
        return dio.post(ApiEndpoints.forgetPasswordAlt, data: data);
      }
      rethrow;
    }
  }

  Future<Response> verifyPassword(Map<String, dynamic> data) async {
    try {
      return await dio.post(ApiEndpoints.verifyPassword, data: data);
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        return dio.post(ApiEndpoints.verifyPasswordAlt, data: data);
      }
      rethrow;
    }
  }

  Future<Response> resetPassword(Map<String, dynamic> data) async {
    try {
      return await dio.post(ApiEndpoints.resetPassword, data: data);
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        // fallback: some backends reuse verifyPassword for reset
        try {
          return await dio.post(ApiEndpoints.resetPasswordAlt, data: data);
        } catch (_) {
          return dio.post(ApiEndpoints.verifyPassword, data: data);
        }
      }
      rethrow;
    }
  }

  // ========== REGISTER EMAIL VERIFICATION ==========

  Future<Response> verifyEmail(Map<String, dynamic> data) async {
    try {
      return await dio.post(ApiEndpoints.verifyEmail, data: data);
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        return dio.post(ApiEndpoints.verifyEmailAlt, data: data);
      }
      rethrow;
    }
  }

  // ========== FORGET PASSWORD EMAIL OTP (new) ==========

  Future<Response> verifyOtp(Map<String, dynamic> data) async {
    try {
      return await dio.post(ApiEndpoints.verifyOtp, data: data);
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        return dio.post(ApiEndpoints.verifyOtpAlt, data: data);
      }
      rethrow;
    }
  }

  Future<Response> resetPasswordKebab(Map<String, dynamic> data) async {
    try {
      return await dio.post(ApiEndpoints.resetPasswordKebab, data: data);
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        return dio.post(ApiEndpoints.resetPasswordKebabAlt, data: data);
      }
      rethrow;
    }
  }
}

typedef VoidCallback = void Function();

typedef GlobalApiErrorCallback = void Function(
    {required String title, required String message, VoidCallback? onTapFunc});
