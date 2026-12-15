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

  test('Ortak renk yoksa alışveriş önerilmez', () {
    const assistant = MissingPieceAssistant(compatibilityRules: []);
    expect(
      assistant.suggestShopping(
        userId: 10,
        selectedClothes: [
          clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
        ],
        wardrobeClothes: [],
        colorNames: {1: 'Beyaz'},
      ),
      isNull,
    );
  });

  test('Ortak renklerden en çok kombin oluşturanı seçer ve başka kullanıcıyı saymaz', () {
    final items = [
      clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
      clothing(id: 2, userId: 10, category: 'Alt giyim', colorId: 2),
    ];
    final assistant = MissingPieceAssistant(
      compatibilityRules: [
        for (final pair in [
          (1, 2),
          (1, 3),
          (2, 3),
          (1, 4),
          (2, 4),
          (1, 5),
          (4, 5),
        ])
          ColorCompatibility(colorId: pair.$1, compatibleColorId: pair.$2),
      ],
    );
    final suggestion = assistant.suggestShopping(
      userId: 10,
      selectedClothes: items,
      wardrobeClothes: [
        ...items,
        clothing(id: 3, userId: 10, category: 'Alt giyim', colorId: 5),
        clothing(id: 4, userId: 99, category: 'Alt giyim', colorId: 2),
      ],
      colorNames: {3: 'Gri', 4: 'Vizon', 5: 'Mavi'},
    );
    expect(suggestion?.searchQuery, 'Vizon ayakkabı');
    expect(suggestion?.wardrobeContribution, 2);
  });
}
