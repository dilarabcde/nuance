class Clothing {
  final int? id;
  final int userId;
  final String name;
  final String imagePath;
  final String category;
  final String season;
  final String style;
  final int colorId;
  final String createdAt;

  Clothing({
    this.id,
    required this.userId,
    required this.name,
    required this.imagePath,
    required this.category,
    required this.season,
    required this.style,
    required this.colorId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'imagePath': imagePath,
      'category': category,
      'season': season,
      'style': style,
      'colorId': colorId,
      'createdAt': createdAt,
    };
  }

  factory Clothing.fromMap(Map<String, dynamic> map) {
    return Clothing(
      id: map['id'] as int?,
      userId: map['userId'] as int,
      name: map['name'] as String,
      imagePath: map['imagePath'] as String,
      category: map['category'] as String,
      season: map['season'] as String,
      style: map['style'] as String,
      colorId: map['colorId'] as int,
      createdAt: map['createdAt'] as String,
    );
  }
}