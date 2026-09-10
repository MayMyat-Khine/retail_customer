class Customer {
  final String? id;
  final String? mongoId;
  final String name;
  final String displayName;
  final String? password;
  final String? phoneNumber;
  final String? image;
  final String? token;
  final String? regionId;

  Customer({
    this.id,
    this.mongoId,
    required this.name,
    required this.displayName,
    this.password,
    this.phoneNumber,
    this.image,
    this.token,
    this.regionId,
  });

  String get pathId => id ?? mongoId ?? '';

  factory Customer.fromJson(Map<String, dynamic> json) {
    final body =
        json['body'] is Map ? Map<String, dynamic>.from(json['body']) : json;
    final rawRegion = body['region'] ?? json['region'];
    final regionId = rawRegion is Map
        ? (rawRegion['id'] ?? rawRegion['_id'])?.toString()
        : rawRegion?.toString();
    return Customer(
      id: body['id']?.toString() ?? json['id']?.toString(),
      mongoId: body['_id']?.toString() ?? json['_id']?.toString(),
      name: body['name']?.toString() ?? json['name']?.toString() ?? '',
      displayName: body['display_name']?.toString() ??
          json['display_name']?.toString() ??
          '',
      password: body['password']?.toString(),
      phoneNumber:
          body['phone_number']?.toString() ?? json['phone_number']?.toString(),
      image: body['image']?.toString() ??
          body['image_url']?.toString() ??
          json['image']?.toString() ??
          json['image_url']?.toString(),
      token: json['token']?.toString(),
      regionId: regionId,
    );
  }

  Map<String, dynamic> toRegisterJson() => {
        'name': name,
        'display_name': displayName,
        if (password != null) 'password': password,
        if (phoneNumber != null && phoneNumber!.isNotEmpty)
          'phone_number': phoneNumber,
      };

  Map<String, dynamic> toUpdateJson() => {
        'name': name,
        'display_name': displayName,
        if (phoneNumber != null) 'phone_number': phoneNumber,
      };
}
