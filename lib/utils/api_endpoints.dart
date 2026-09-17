class ApiEndpoints {
  ApiEndpoints._();

  //AUTH
  static const String login = "/api/v1/loginCustomer";
  static const String countries = '/api/v1/countries';
  static const String currencyRates = '/api/v1/currencyRates';

  // CUSTOMER AUTH & PROFILE
  static const String customer = '/api/v1/customer';
  static String customerById(String id) => '/api/customer/$id';
  // Profile update uses user endpoint per plan when backend maps customer to user id
  static String userById(String id) => '/api/user/$id';

  // BRANCH
  static const String branches = '/api/v1/branches';
  static String branchById(String id) => '/api/branch/$id';

  // CATEGORY
  static const String categories = '/api/v1/category';
  static String categoriesWithPagination(
    int page,
    int limit, {
    String? search,
  }) {
    var endpoint = "/api/v1/categories?page=$page&limit=$limit";
    if (search != null && search.trim().isNotEmpty) {
      endpoint += "&search=${Uri.encodeComponent(search)}";
    }
    return endpoint;
  }

  // BRAND
  static const String brands = '/api/v1/brands';
  static String brandsWithPagination(
    int page,
    int limit, {
    String? search,
  }) {
    var endpoint = "/api/v1/brands?page=$page&limit=$limit";
    if (search != null && search.trim().isNotEmpty) {
      endpoint += "&search=${Uri.encodeComponent(search)}";
    }
    return endpoint;
  }

  // PRODUCT
  // static const String products =
  //     "/api/v1/customer/branch/:id/products"; //'/api/v1/customer/products';
  static String productById(String bid, String pid) =>
      "/api/v1/customer/branch/$bid/product/$pid";
  // '/api/product/$id';
  static String productsByBranch(String branchId) =>
      '/api/v1/customer/branch/$branchId/products';
  static String productshWithPaginationFilter(
    String bid,
    int page,
    int count, {
    String? search,
    String? categoryId,
    String? brandId,
  }) {
    var endpoint = "/api/v1/products?page=$page&limit=$count&branchId=$bid";

    if (search != null && search.trim().isNotEmpty) {
      endpoint += "&search=${Uri.encodeComponent(search)}";
    }
    if (categoryId != null && categoryId.trim().isNotEmpty) {
      endpoint += "&categoryId=${Uri.encodeComponent(categoryId)}";
    }
    if (brandId != null && brandId.trim().isNotEmpty) {
      endpoint +=
          "&brandId=${Uri.encodeComponent(brandId)}&brand=${Uri.encodeComponent(brandId)}";
    }
    print("Product Endpoint $endpoint");

    return endpoint;
  }

  // FORGET PASSWORD (OTP flow)
  static const String forgetPassword = '/api/v1/forgetPassword';
  static const String forgetPasswordAlt = '/forgetPassword';
  static const String verifyPassword = '/api/v1/verifyPassword';
  static const String verifyPasswordAlt = '/verifyPassword';
  static const String resetPassword = '/api/v1/resetPassword';
  static const String resetPasswordAlt = '/resetPassword';

  // REGISTER EMAIL VERIFICATION
  static const String verifyEmail = '/api/v1/verify-email';
  static const String verifyEmailAlt = '/verify-email';

  // FORGET PASSWORD EMAIL OTP (new spec - kebab)
  static const String verifyOtp = '/api/v1/verify-otp';
  static const String verifyOtpAlt = '/verify-otp';
  static const String resetPasswordKebab = '/api/v1/reset-password';
  static const String resetPasswordKebabAlt = '/reset-password';

  // ORDER
  static const String order = '/api/v1/order';
  static const String orders = '/api/v1//orders/me';
  static String orderById(String id) => '/api/v1/order/me/$id';
}
