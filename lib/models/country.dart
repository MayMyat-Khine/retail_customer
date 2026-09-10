class Country {
  final String id;
  final String code;
  final String dialCode;
  final String currency;

  const Country({
    required this.id,
    required this.code,
    required this.dialCode,
    required this.currency,
  });

  factory Country.fromJson(Map<String, dynamic> json) {
    return Country(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      code: (json['code'] ?? json['country_code'] ?? '').toString(),
      dialCode: (json['dialCode'] ?? json['dial_code'] ?? '').toString(),
      currency: (json['currency'] ??
              json['currency_code'] ??
              json['currencyCode'] ??
              '')
          .toString(),
    );
  }

  String get label => '$code $dialCode';
}
