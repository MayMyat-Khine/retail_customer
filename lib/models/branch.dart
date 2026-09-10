class Branch {
  final String? id;
  final String? mongoId;
  final String name;
  final String address;

  Branch({this.id, this.mongoId, required this.name, required this.address});

  String get pathId => mongoId ?? id ?? '';

  factory Branch.fromJson(Map<String, dynamic> json) {
    return Branch(
      id: json['id']?.toString(),
      mongoId: json['_id']?.toString(),
      name: json['name']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
    );
  }
}
