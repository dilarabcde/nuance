import 'package:flutter_test/flutter_test.dart';
import 'package:nuance/core/models/clothing.dart';
import 'package:nuance/core/models/color_compatibility.dart';
import 'package:nuance/features/outfit/outfit_suggestion_engine.dart';

void main() {
  final compatibilityRules = [
    ColorCompatibility(colorId: 1, compatibleColorId: 2),
    ColorCompatibility(colorId: 1, compatibleColorId: 3),
    ColorCompatibility(colorId: 2, compatibleColorId: 3),
  ];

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

  test('uyumlu temel ve tamamlayıcı kategorileri öneriye ekler', () {
    final engine = OutfitSuggestionEngine(
      compatibilityRules: compatibilityRules,
    );
    final suggestions = engine.suggest(
      userId: 10,
      clothes: [
        clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
        clothing(id: 2, userId: 10, category: 'Alt giyim', colorId: 2),
        clothing(id: 3, userId: 10, category: 'Ayakkabı', colorId: 3),
        clothing(id: 4, userId: 10, category: 'Dış giyim', colorId: 1),
        clothing(id: 5, userId: 10, category: 'Çanta', colorId: 1),
        clothing(id: 6, userId: 10, category: 'Aksesuar', colorId: 1),
      ],
    );

    expect(suggestions, isNotEmpty);
    expect(suggestions.first.clothes.map((item) => item.id).toList(), [
      1,
      2,
      3,
      4,
      5,
      6,
    ]);
  });

  test('başka kullanıcının kıyafetlerini önermez', () {
    final engine = OutfitSuggestionEngine(
      compatibilityRules: compatibilityRules,
    );
    final suggestions = engine.suggest(
      userId: 10,
      clothes: [
        clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
        clothing(id: 2, userId: 99, category: 'Alt giyim', colorId: 2),
        clothing(id: 3, userId: 99, category: 'Ayakkabı', colorId: 3),
      ],
    );

    expect(suggestions, isEmpty);
  });

  test('uyumlu renk bulunmadığında öneri oluşturmaz', () {
    final engine = OutfitSuggestionEngine(compatibilityRules: const []);
    final suggestions = engine.suggest(
      userId: 10,
      clothes: [
        clothing(id: 1, userId: 10, category: 'Üst giyim', colorId: 1),
        clothing(id: 2, userId: 10, category: 'Alt giyim', colorId: 2),
      ],
    );

    expect(suggestions, isEmpty);
  });
}
