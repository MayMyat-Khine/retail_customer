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
  }) {
    var endpoint = "/api/v1/products?page=$page&limit=$count&branchId=$bid";

    if (search != null && search.trim().isNotEmpty) {
      endpoint += "&search=${Uri.encodeComponent(search)}";
    }
    print("Product Endpoint $endpoint");

    return endpoint;
  }

  // ORDER
  static const String order = '/api/v1/order';
  static const String orders = '/api/v1//orders/me';
  static String orderById(String id) => '/api/v1/order/me/$id';
}
