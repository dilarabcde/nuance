class ColorModel {
  final int? id;
  final String name;
  final String hex;
  final int red;
  final int green;
  final int blue;

  ColorModel({
    this.id,
    required this.name,
    required this.hex,
    required this.red,
    required this.green,
    required this.blue,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'hex': hex,
      'red': red,
      'green': green,
      'blue': blue,
    };
  }

  factory ColorModel.fromMap(Map<String, dynamic> map) {
    return ColorModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      hex: map['hex'] as String,
      red: map['red'] as int,
      green: map['green'] as int,
      blue: map['blue'] as int,
    );
  }
}
