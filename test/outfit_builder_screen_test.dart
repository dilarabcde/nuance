import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nuance/core/models/clothing.dart';
import 'package:nuance/core/models/color_compatibility.dart';
import 'package:nuance/core/models/outfit.dart';
import 'package:nuance/features/outfit/outfit_builder_screen.dart';
import 'package:nuance/features/outfit/outfit_repository.dart';

void main() {
  testWidgets('seçilen kıyafetlerle kombini kaydeder', (
    WidgetTester tester,
  ) async {
    final clothes = [
      Clothing(
        id: 1,
        userId: 10,
        name: 'Beyaz gömlek',
        imagePath: '',
        category: 'Üst giyim',
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: 1,
        createdAt: '2026-12-10',
      ),
      Clothing(
        id: 2,
        userId: 10,
        name: 'Siyah pantolon',
        imagePath: '',
        category: 'Alt giyim',
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: 2,
        createdAt: '2026-12-10',
      ),
    ];

    final repository = FakeOutfitRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: clothes,
          compatibilityRules: const [],
          repository: repository,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'İş toplantısı');
    await tester.tap(find.byType(CheckboxListTile).at(0));
    await tester.tap(find.byType(CheckboxListTile).at(1));
    await tester.tap(find.text('Kombini kaydet'));
    await tester.pumpAndSettle();

    expect(repository.savedUserId, 10);
    expect(repository.savedName, 'İş toplantısı');
    expect(repository.savedClothes, clothes);
  });

  testWidgets('kıyafet seçilmeden kaydedilmez', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: const [],
          compatibilityRules: const [],
          repository: FakeOutfitRepository(),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Günlük kombini');
    await tester.tap(find.text('Kombini kaydet'));
    await tester.pump();

    expect(find.text('En az bir kıyafet seçin.'), findsOneWidget);
  });

  testWidgets('uyumlu kıyafetlerden otomatik kombin önerir', (
    WidgetTester tester,
  ) async {
    final clothes = [
      Clothing(
        id: 1,
        userId: 10,
        name: 'Krem gömlek',
        imagePath: '',
        category: 'Üst giyim',
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: 1,
        createdAt: '2026-12-10',
      ),
      Clothing(
        id: 2,
        userId: 10,
        name: 'Siyah pantolon',
        imagePath: '',
        category: 'Alt giyim',
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: 2,
        createdAt: '2026-12-10',
      ),
      Clothing(
        id: 3,
        userId: 10,
        name: 'Kahverengi ayakkabı',
        imagePath: '',
        category: 'Ayakkabı',
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: 3,
        createdAt: '2026-12-10',
      ),
    ];
    final compatibilityRules = [
      ColorCompatibility(colorId: 1, compatibleColorId: 2),
      ColorCompatibility(colorId: 1, compatibleColorId: 3),
      ColorCompatibility(colorId: 2, compatibleColorId: 3),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: clothes,
          compatibilityRules: compatibilityRules,
          repository: FakeOutfitRepository(),
        ),
      ),
    );

    await tester.tap(find.text('Otomatik öner'));
    await tester.pump();

    final checkboxes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(checkboxes.every((checkbox) => checkbox.value == true), isTrue);
  });

  testWidgets('kayıtlı kombinleri listeler', (WidgetTester tester) async {
    final savedOutfit = SavedOutfit(
      outfit: Outfit(id: 1, name: 'İş toplantısı', createdAt: '2026-12-10'),
      clothes: [
        Clothing(
          id: 1,
          userId: 10,
          name: 'Beyaz gömlek',
          imagePath: '',
          category: 'Üst giyim',
          season: 'İlkbahar',
          style: 'Klasik',
          colorId: 1,
          createdAt: '2026-12-10',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: const [],
          compatibilityRules: const [],
          repository: FakeOutfitRepository(savedOutfits: [savedOutfit]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kayıtlı Kombinler'));
    await tester.pumpAndSettle();

    expect(find.text('İş toplantısı'), findsOneWidget);
    expect(find.text('Beyaz gömlek'), findsOneWidget);
  });

  testWidgets('favori kombinleri ayrı listeler', (WidgetTester tester) async {
    final favoriteOutfit = SavedOutfit(
      outfit: Outfit(
        id: 1,
        name: 'Favori kombini',
        createdAt: '2026-12-10',
        isFavorite: true,
      ),
      clothes: const [],
    );
    final regularOutfit = SavedOutfit(
      outfit: Outfit(id: 2, name: 'Normal kombini', createdAt: '2026-12-10'),
      clothes: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: const [],
          compatibilityRules: const [],
          repository: FakeOutfitRepository(
            savedOutfits: [favoriteOutfit, regularOutfit],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favoriler'));
    await tester.pumpAndSettle();

    expect(find.text('Favori kombini'), findsOneWidget);
    expect(find.text('Normal kombini'), findsNothing);
  });

  testWidgets('kayıtlı kombini favoriye ekler', (WidgetTester tester) async {
    final repository = FakeOutfitRepository(
      savedOutfits: [
        SavedOutfit(
          outfit: Outfit(id: 1, name: 'İş toplantısı', createdAt: '2026-12-10'),
          clothes: const [],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: const [],
          compatibilityRules: const [],
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kayıtlı Kombinler'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favoriye ekle'));
    await tester.pumpAndSettle();

    expect(repository.favoriteUserId, 10);
    expect(repository.favoriteOutfitId, 1);
    expect(repository.favoriteValue, isTrue);
  });

  testWidgets('eksik parça önerisini seçili kombine ekler', (
    WidgetTester tester,
  ) async {
    Clothing clothing({
      required int id,
      required String category,
      required int colorId,
    }) {
      return Clothing(
        id: id,
        userId: 10,
        name: 'Kıyafet $id',
        imagePath: '',
        category: category,
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: colorId,
        createdAt: '2026-12-10',
      );
    }

    final clothes = [
      clothing(id: 1, category: 'Üst giyim', colorId: 1),
      clothing(id: 2, category: 'Alt giyim', colorId: 2),
      clothing(id: 3, category: 'Ayakkabı', colorId: 3),
    ];
    final compatibilityRules = [
      ColorCompatibility(colorId: 1, compatibleColorId: 2),
      ColorCompatibility(colorId: 1, compatibleColorId: 3),
      ColorCompatibility(colorId: 2, compatibleColorId: 3),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: clothes,
          compatibilityRules: compatibilityRules,
          repository: FakeOutfitRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CheckboxListTile).at(0));
    await tester.tap(find.byType(CheckboxListTile).at(1));
    await tester.tap(find.text('Eksik parça öner'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Kıyafet 3'),
      ),
    );
    await tester.pumpAndSettle();

    final checkboxes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(checkboxes.every((checkbox) => checkbox.value == true), isTrue);
  });

  testWidgets('uygun parça yoksa alışveriş aramasını açar', (
    WidgetTester tester,
  ) async {
    final clothes = [
      Clothing(
        id: 1,
        userId: 10,
        name: 'Beyaz gömlek',
        imagePath: '',
        category: 'Üst giyim',
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: 1,
        createdAt: '2026-12-10',
      ),
      Clothing(
        id: 2,
        userId: 10,
        name: 'Siyah pantolon',
        imagePath: '',
        category: 'Alt giyim',
        season: 'İlkbahar',
        style: 'Klasik',
        colorId: 2,
        createdAt: '2026-12-10',
      ),
    ];
    Uri? launchedUri;

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: clothes,
          compatibilityRules: [
            ColorCompatibility(colorId: 1, compatibleColorId: 2),
            ColorCompatibility(colorId: 1, compatibleColorId: 3),
            ColorCompatibility(colorId: 2, compatibleColorId: 3),
          ],
          repository: FakeOutfitRepository(),
          launchSearch: (uri) async {
            launchedUri = uri;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CheckboxListTile).at(0));
    await tester.tap(find.byType(CheckboxListTile).at(1));
    await tester.tap(find.text('Eksik parça öner'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 farklı kombin'), findsOneWidget);
    await tester.tap(find.text('Alışverişte ara'));
    await tester.pumpAndSettle();

    expect(launchedUri?.host, 'www.trendyol.com');
    expect(launchedUri?.queryParameters['q'], 'Vizon ayakkabı');
  });

  testWidgets('kayıtlı kombini düzenler', (WidgetTester tester) async {
    final clothing = Clothing(
      id: 1,
      userId: 10,
      name: 'Beyaz gömlek',
      imagePath: '',
      category: 'Üst giyim',
      season: 'İlkbahar',
      style: 'Klasik',
      colorId: 1,
      createdAt: '2026-12-10',
    );
    final repository = FakeOutfitRepository(
      savedOutfits: [
        SavedOutfit(
          outfit: Outfit(id: 1, name: 'İş toplantısı', createdAt: '2026-12-10'),
          clothes: [clothing],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: [clothing],
          compatibilityRules: const [],
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kayıtlı Kombinler'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kombini düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Yeni isim');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(repository.updatedUserId, 10);
    expect(repository.updatedOutfitId, 1);
    expect(repository.updatedName, 'Yeni isim');
    expect(repository.updatedClothes, [clothing]);
  });

  testWidgets('kayıtlı kombini siler', (WidgetTester tester) async {
    final repository = FakeOutfitRepository(
      savedOutfits: [
        SavedOutfit(
          outfit: Outfit(id: 1, name: 'İş toplantısı', createdAt: '2026-12-10'),
          clothes: const [],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OutfitBuilderScreen(
          userId: 10,
          clothes: const [],
          compatibilityRules: const [],
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kayıtlı Kombinler'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kombini sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();

    expect(repository.deletedUserId, 10);
    expect(repository.deletedOutfitId, 1);
  });
}

class FakeOutfitRepository implements OutfitRepository {
  @override
  Future<Map<int, String>> loadColorNames() async => {3: 'Vizon'};

  FakeOutfitRepository({this.savedOutfits = const []});

  final List<SavedOutfit> savedOutfits;
  int? savedUserId;
  String? savedName;
  List<Clothing>? savedClothes;
  int? favoriteUserId;
  int? favoriteOutfitId;
  bool? favoriteValue;
  int? updatedUserId;
  int? updatedOutfitId;
  String? updatedName;
  List<Clothing>? updatedClothes;
  int? deletedUserId;
  int? deletedOutfitId;

  @override
  Future<int> saveOutfit({
    required int userId,
    required String name,
    required List<Clothing> clothes,
  }) async {
    savedUserId = userId;
    savedName = name;
    savedClothes = clothes;
    return 1;
  }

  @override
  Future<List<SavedOutfit>> loadOutfits({required int userId}) async {
    return savedOutfits;
  }

  @override
  Future<void> setFavorite({
    required int userId,
    required int outfitId,
    required bool isFavorite,
  }) async {
    favoriteUserId = userId;
    favoriteOutfitId = outfitId;
    favoriteValue = isFavorite;
  }

  @override
  Future<void> updateOutfit({
    required int userId,
    required int outfitId,
    required String name,
    required List<Clothing> clothes,
  }) async {
    updatedUserId = userId;
    updatedOutfitId = outfitId;
    updatedName = name;
    updatedClothes = clothes;
  }

  @override
  Future<void> deleteOutfit({
    required int userId,
    required int outfitId,
  }) async {
    deletedUserId = userId;
    deletedOutfitId = outfitId;
  }
}
