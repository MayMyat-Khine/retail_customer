class Category {
  final String id;
  final String name;
  final String? image;
  final String? description;

  const Category({
    required this.id,
    required this.name,
    this.image,
    this.description,
  });

  String get pathId => id;

  factory Category.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['_id'] ?? json['category_id'] ?? '';
    final rawName = json['name'] ?? json['category_name'] ?? json['title'] ?? '';
    dynamic rawImg = json['image'] ?? json['images'] ?? json['icon'] ?? json['imageUrl'];
    String? imgStr;
    if (rawImg is List && rawImg.isNotEmpty) {
      imgStr = rawImg.first?.toString();
    } else if (rawImg is String && rawImg.isNotEmpty) {
      imgStr = rawImg;
    }
    return Category(
      id: rawId.toString(),
      name: rawName.toString(),
      image: imgStr,
      description: (json['description'] ?? json['desc'])?.toString(),
    );
  }
}
