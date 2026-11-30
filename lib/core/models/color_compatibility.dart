class ColorCompatibility {
  final int? id;
  final int colorId;
  final int compatibleColorId;

  ColorCompatibility({
    this.id,
    required this.colorId,
    required this.compatibleColorId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'colorId': colorId,
      'compatibleColorId': compatibleColorId,
    };
  }

  factory ColorCompatibility.fromMap(Map<String, dynamic> map) {
    return ColorCompatibility(
      id: map['id'] as int?,
      colorId: map['colorId'] as int,
      compatibleColorId: map['compatibleColorId'] as int,
    );
  }
}