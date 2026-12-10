import 'package:flutter_test/flutter_test.dart';
import 'package:nuance/core/models/clothing.dart';
import 'package:nuance/core/models/color_compatibility.dart';
import 'package:nuance/features/outfit/missing_piece_assistant.dart';

void main() {
  Clothing clothing({
    required int id,
    required int userId,
    required String category,
    required int colorId,
  }) {
    return Clothing(
      id: id,
      userId: userId,
      name: 'Kıyafet $id',
      imagePath: '',
      category: category,
      season: 'İlkbahar',
      style: 'Klasik',
      colorId: colorId,
      createdAt: '2026-12-10',
    );
  }

  test('uyumlu eksik parçayı gardırop katkısıyla önerir', () {
    final assistant = MissingPieceAssistant(
      compatibilityRules: [
        ColorCompatibility(colorId: 1, compatibleColorId: 2),
        ColorCompatibility(colorId: 1, compatibleColorId: 3),
        ColorCompatibility(colorId: 2, compatibleColorId: 3),
      ],
    );
    final selected = [
      clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
      clothing(id: 2, userId: 10, category: 'Alt giyim', colorId: 2),
    ];
    final wardrobe = [
      ...selected,
      clothing(id: 3, userId: 10, category: 'Ayakkabı', colorId: 3),
      clothing(id: 4, userId: 10, category: 'Çanta', colorId: 3),
      clothing(id: 5, userId: 10, category: 'Aksesuar', colorId: 99),
    ];

    final suggestions = assistant.suggest(
      userId: 10,
      selectedClothes: selected,
      wardrobeClothes: wardrobe,
    );

    expect(suggestions.map((item) => item.clothing.id).toList(), [3, 4]);
    expect(suggestions.map((item) => item.wardrobeContribution).toList(), [
      2,
      2,
    ]);
  });

  test('başka kullanıcıya ait parçayı önermez', () {
    final assistant = MissingPieceAssistant(compatibilityRules: const []);
    final suggestions = assistant.suggest(
      userId: 10,
      selectedClothes: [
        clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
      ],
      wardrobeClothes: [
        clothing(id: 2, userId: 99, category: 'Alt giyim', colorId: 1),
      ],
    );

    expect(suggestions, isEmpty);
  });

  test('gardıropta parça yoksa alışveriş önerisi oluşturur', () {
    final assistant = MissingPieceAssistant(compatibilityRules: const []);
    final suggestion = assistant.suggestShopping(
      selectedClothes: [
        clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
        clothing(id: 2, userId: 10, category: 'Alt giyim', colorId: 2),
      ],
    );

    expect(suggestion?.category, 'ayakkabı');
    expect(suggestion?.compatibleColorIds, [1, 2]);
    expect(suggestion?.searchQuery, 'ayakkabı uyumlu renk 1 2');
  });
}
