class Outfit {
  final int? id;
  final String name;
  final String createdAt;
  final bool isFavorite;

  Outfit({
    this.id,
    required this.name,
    required this.createdAt,
    this.isFavorite = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt,
      'isFavorite': isFavorite ? 1 : 0,
    };
  }

  factory Outfit.fromMap(Map<String, dynamic> map) {
    return Outfit(
      id: map['id'] as int?,
      name: map['name'] as String,
      createdAt: map['createdAt'] as String,
      isFavorite: map['isFavorite'] == 1,
    );
  }
}