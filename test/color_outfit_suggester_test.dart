import 'package:flutter_test/flutter_test.dart';
import 'package:nuance/core/models/clothing.dart';
import 'package:nuance/core/models/color_compatibility.dart';
import 'package:nuance/features/assistant/color_outfit_suggester.dart';

void main() {
  const suggester = ColorOutfitSuggester();

  Clothing clothing({
    required int id,
    required int userId,
    required String name,
    required String category,
    required int colorId,
  }) => Clothing(
    id: id,
    userId: userId,
    name: name,
    imagePath: '',
    category: category,
    season: 'Her mevsim',
    style: 'Günlük',
    colorId: colorId,
    createdAt: '2026-12-12T00:00:00.000Z',
  );

  test('keeps compatible outfits that include a scanned or matching color', () {
    final clothes = [
      clothing(
        id: 1,
        userId: 7,
        name: 'Bej gömlek',
        category: 'Üst giyim',
        colorId: 3,
      ),
      clothing(
        id: 2,
        userId: 7,
        name: 'Krem pantolon',
        category: 'Alt giyim',
        colorId: 2,
      ),
      clothing(
        id: 3,
        userId: 7,
        name: 'Mavi gömlek',
        category: 'Üst giyim',
        colorId: 5,
      ),
      clothing(
        id: 4,
        userId: 9,
        name: 'Başka kullanıcının pantolonu',
        category: 'Alt giyim',
        colorId: 2,
      ),
    ];
    final rules = [
      ColorCompatibility(colorId: 3, compatibleColorId: 2),
      ColorCompatibility(colorId: 5, compatibleColorId: 2),
    ];

    final result = suggester.suggest(
      userId: 7,
      clothes: clothes,
      scannedColorIds: const [1],
      compatibleColorIds: const [3],
      compatibilityRules: rules,
    );

    expect(result, hasLength(1));
    expect(result.single.clothes.map((item) => item.name), [
      'Bej gömlek',
      'Krem pantolon',
    ]);
  });

  test('returns no suggestions when no color was scanned', () {
    final result = suggester.suggest(
      userId: 7,
      clothes: const [],
      scannedColorIds: const [],
      compatibleColorIds: const [3],
      compatibilityRules: const [],
    );

    expect(result, isEmpty);
  });
}
