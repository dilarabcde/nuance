import 'package:sqflite/sqflite.dart';

class SeedData {
  static Future<void> insertColors(Database db) async {
    final colors = <String, String>{
      'Siyah': '#000000',
      'Beyaz': '#FFFFFF',
      'Gri': '#808080',
      'Antrasit': '#454545',
      'Krem': '#F4EFDF',
      'Bej': '#D8C3A5',
      'Kahverengi': '#795548',
      'Camel': '#C19A6B',
      'Bordo': '#800020',
      'Kırmızı': '#DC2626',
      'Pembe': '#EAA3BD',
      'Pudra': '#D8A7A7',
      'Lacivert': '#000080',
      'Mavi': '#2563EB',
      'Açık Mavi': '#A5C9E5',
      'Turkuaz': '#40B8AF',
      'Mor': '#804D9B',
      'Lila': '#C7B5E5',
      'Yeşil': '#38834A',
      'Haki': '#72764C',
      'Zeytin Yeşili': '#808000',
      'Mint': '#A8D9BB',
      'Sarı': '#F5D547',
      'Hardal': '#D5A021',
      'Turuncu': '#E88432',
      'Kiremit': '#B65C43',
      'Mercan': '#E8837B',
      'Vizon': '#A59789',
      'Füme': '#686868',
      'Ekru': '#EDE5D4',
    };

    final batch = db.batch();

    for (final color in colors.entries) {
      final rgb = int.parse(
        color.value.substring(1),
        radix: 16,
      );

      batch.insert(
        'colors',
        {
          'name': color.key,
          'hex': color.value,
          'red': (rgb >> 16) & 255,
          'green': (rgb >> 8) & 255,
          'blue': rgb & 255,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await batch.commit(noResult: true);
  }

  static Future<void> insertColorCompatibility(
    Database db,
  ) async {
    final colors = await db.query('colors');

    final colorIds = <String, int>{
      for (final color in colors)
        color['name'] as String: color['id'] as int,
    };

    final rules = <String, List<String>>{
      'Siyah': ['Beyaz', 'Gri', 'Bej', 'Bordo', 'Krem'],
      'Beyaz': ['Mavi', 'Lacivert', 'Haki', 'Pembe'],
      'Gri': ['Bordo', 'Pembe', 'Lacivert', 'Lila'],
      'Antrasit': ['Beyaz', 'Gri', 'Krem'],
      'Krem': ['Kahverengi', 'Haki', 'Bordo'],
      'Bej': ['Kahverengi', 'Lacivert', 'Haki', 'Bordo'],
      'Kahverengi': ['Açık Mavi', 'Krem', 'Camel'],
      'Camel': ['Siyah', 'Beyaz', 'Lacivert'],
      'Kırmızı': ['Siyah', 'Beyaz', 'Bej'],
      'Pudra': ['Gri', 'Beyaz', 'Krem'],
      'Mavi': ['Beyaz', 'Bej', 'Gri'],
      'Açık Mavi': ['Beyaz', 'Lacivert', 'Bej'],
      'Turkuaz': ['Beyaz', 'Bej', 'Lacivert'],
      'Mor': ['Gri', 'Siyah', 'Krem'],
      'Lila': ['Beyaz', 'Gri', 'Bej'],
      'Yeşil': ['Beyaz', 'Bej', 'Kahverengi'],
      'Zeytin Yeşili': ['Krem', 'Bej', 'Kahverengi'],
      'Mint': ['Beyaz', 'Krem', 'Gri'],
      'Sarı': ['Lacivert', 'Beyaz', 'Gri'],
      'Hardal': ['Kahverengi', 'Lacivert', 'Krem'],
      'Turuncu': ['Bej', 'Beyaz', 'Lacivert'],
      'Kiremit': ['Krem', 'Bej', 'Kahverengi'],
      'Mercan': ['Beyaz', 'Bej', 'Lacivert'],
      'Vizon': ['Krem', 'Siyah', 'Beyaz'],
      'Füme': ['Beyaz', 'Gri', 'Bordo'],
      'Ekru': ['Kahverengi', 'Haki', 'Lacivert'],
    };

    final batch = db.batch();

    for (final rule in rules.entries) {
      final firstId = colorIds[rule.key]!;

      for (final compatibleColor in rule.value) {
        final secondId = colorIds[compatibleColor]!;

        batch.insert(
          'color_compatibility',
          {
            'colorId': firstId,
            'compatibleColorId': secondId,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        batch.insert(
          'color_compatibility',
          {
            'colorId': secondId,
            'compatibleColorId': firstId,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }

    await batch.commit(noResult: true);
  }
}