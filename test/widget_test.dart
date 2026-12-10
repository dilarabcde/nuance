import 'package:flutter_test/flutter_test.dart';
import 'package:nuance/core/models/clothing.dart';
import 'package:nuance/features/outfit/outfit_repository.dart';
import 'package:nuance/main.dart';

void main() {
  testWidgets('ana giriş Kombin Stüdyosu ekranını açar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        userId: 10,
        clothes: const <Clothing>[],
        compatibilityRules: const [],
        repository: FakeOutfitRepository(),
      ),
    );

    expect(find.text('Kombin Stüdyosu'), findsOneWidget);
    expect(find.text('Gardıropta gösterilecek kıyafet yok.'), findsOneWidget);
  });
}

class FakeOutfitRepository implements OutfitRepository {
  @override
  Future<int> saveOutfit({
    required int userId,
    required String name,
    required List<Clothing> clothes,
  }) async {
    return 1;
  }

  @override
  Future<List<SavedOutfit>> loadOutfits({required int userId}) async {
    return const [];
  }

  @override
  Future<void> setFavorite({
    required int userId,
    required int outfitId,
    required bool isFavorite,
  }) async {}

  @override
  Future<void> updateOutfit({
    required int userId,
    required int outfitId,
    required String name,
    required List<Clothing> clothes,
  }) async {}

  @override
  Future<void> deleteOutfit({
    required int userId,
    required int outfitId,
  }) async {}
}
