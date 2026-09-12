class Brand {
  final String id;
  final String name;
  final String? image;
  final String? description;

  const Brand({
    required this.id,
    required this.name,
    this.image,
    this.description,
  });

  String get pathId => id;

  factory Brand.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['_id'] ?? json['brand_id'] ?? '';
    final rawName = json['name'] ?? json['brand_name'] ?? json['title'] ?? '';
    dynamic rawImg = json['image'] ?? json['images'] ?? json['logo'] ?? json['icon'] ?? json['imageUrl'];
    String? imgStr;
    if (rawImg is List && rawImg.isNotEmpty) {
      imgStr = rawImg.first?.toString();
    } else if (rawImg is String && rawImg.isNotEmpty) {
      imgStr = rawImg;
    }
    return Brand(
      id: rawId.toString(),
      name: rawName.toString(),
      image: imgStr,
      description: (json['description'] ?? json['desc'])?.toString(),
    );
  }
}
