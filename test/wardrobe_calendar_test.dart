import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nuance/core/theme/app_theme.dart';
import 'package:nuance/features/calendar/calendar_screen.dart';
import 'package:nuance/features/wardrobe/home_screen.dart';
import 'package:sqflite/sqflite.dart';

const _sqlite = MethodChannel('com.tekartik.sqflite');

void _mockSqlite({
  required List<Map<String, Object?>> Function(String, List<Object?>) query,
  Future<Object?> Function(MethodCall)? write,
}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_sqlite, (call) async {
    switch (call.method) {
      case 'getDatabasesPath':
        return '/test';
      case 'openDatabase':
        return 1;
      case 'execute':
        final sql = (call.arguments as Map<Object?, Object?>)['sql'] as String;
        if (sql.trimLeft().startsWith('INSERT INTO calendar_entries')) {
          if (write != null) return write(call);
          throw StateError('Beklenmeyen takvim kaydı.');
        }
        return null;
      case 'query':
        final arguments = call.arguments as Map<Object?, Object?>;
        final sql = arguments['sql'] as String;
        if (sql == 'PRAGMA user_version') {
          return [
            {'user_version': 1},
          ];
        }
        final values = arguments['arguments'] as List<Object?>? ?? [];
        return query(sql, values);
      default:
        if (write != null) return write(call);
        throw UnsupportedError(call.method);
    }
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_sqlite, null));
}

Map<String, Object?> _clothing({
  required int id,
  required String name,
  required String category,
  required int colorId,
  required String colorName,
}) => {
  'id': id,
  'userId': 7,
  'name': name,
  'imagePath': '/test/bulunmayan-fotograf.jpg',
  'category': category,
  'season': 'Yaz',
  'style': 'Günlük',
  'colorId': colorId,
  'colorName': colorName,
  'createdAt': '2026-12-01',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactory = databaseFactorySqflitePlugin;

  testWidgets('Dar ekranda filtreler ve takvim işlemleri erişilebilir', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('FROM clothes')) {
          return [
            _clothing(
              id: 1,
              name: 'Beyaz gömlek',
              category: 'Üst giyim',
              colorId: 1,
              colorName: 'Beyaz',
            ),
          ];
        }
        return [];
      },
    );
    Future<void> showScreen(Widget screen) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 740),
              textScaler: TextScaler.linear(1.3),
            ),
            child: screen,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await showScreen(const HomeScreen(userId: 7));
    final category = tester.getTopLeft(find.text('Tüm kategoriler'));
    final color = tester.getTopLeft(find.text('Tüm renkler'));
    expect(color.dy, greaterThan(category.dy));
    expect(color.dx, category.dx);
    await showScreen(const CalendarScreen(userId: 7));
    final add = find.text('Kombin ekle');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(
      find.text('Takvime eklenebilecek geçerli bir kombin bulunamadı.'),
      findsOneWidget,
    );
  });

  testWidgets('Kıyafet satırı ayrıntı penceresini açar', (tester) async {
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('AS outfitName')) return [];
        expect(values, [7]);
        expect(sql, contains('clothes.userId = ?'));
        return [
          _clothing(
            id: 1,
            name: 'Deneme gömleği',
            category: 'Üst giyim',
            colorId: 1,
            colorName: 'Beyaz',
          ),
        ];
      },
    );

    await tester.pumpWidget(const MaterialApp(home: HomeScreen(userId: 7)));
    await tester.pumpAndSettle();
    expect(find.text('1 kıyafet · 1 kategori'), findsOneWidget);
    await tester.tap(find.text('Deneme gömleği'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Mevsim: Yaz'), findsOneWidget);
    expect(find.text('Stil: Günlük'), findsOneWidget);
    await tester.tap(find.text('Kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Kategori ve renk filtreleri birlikte uygulanır', (tester) async {
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('AS outfitName')) return [];
        expect(values, [7]);
        return [
          _clothing(
            id: 1,
            name: 'Beyaz gömlek',
            category: 'Üst giyim',
            colorId: 1,
            colorName: 'Beyaz',
          ),
          _clothing(
            id: 2,
            name: 'Siyah gömlek',
            category: 'Üst giyim',
            colorId: 2,
            colorName: 'Siyah',
          ),
          _clothing(
            id: 3,
            name: 'Beyaz pantolon',
            category: 'Alt giyim',
            colorId: 1,
            colorName: 'Beyaz',
          ),
        ];
      },
    );

    await tester.pumpWidget(const MaterialApp(home: HomeScreen(userId: 7)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tüm kategoriler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Üst giyim').last);
    await tester.pumpAndSettle();
    expect(find.text('Beyaz pantolon'), findsNothing);
    expect(find.text('Siyah gömlek'), findsOneWidget);

    await tester.tap(find.text('Tüm renkler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beyaz').last);
    await tester.pumpAndSettle();
    expect(find.text('Beyaz gömlek'), findsOneWidget);
    expect(find.text('Siyah gömlek'), findsNothing);
    expect(find.text('Beyaz pantolon'), findsNothing);
    expect(find.text('3 kıyafet · 2 kategori'), findsOneWidget);
  });

  testWidgets('Son beyaz parça silinince yalnızca renk filtresi temizlenir', (
    tester,
  ) async {
    var deleted = false;
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('AS outfitName')) return [];
        return [
          if (!deleted)
            _clothing(
              id: 1,
              name: 'Beyaz gömlek',
              category: 'Üst giyim',
              colorId: 1,
              colorName: 'Beyaz',
            ),
          _clothing(
            id: 2,
            name: 'Siyah kazak',
            category: 'Üst giyim',
            colorId: 2,
            colorName: 'Siyah',
          ),
          _clothing(
            id: 3,
            name: 'Siyah etek',
            category: 'Alt giyim',
            colorId: 2,
            colorName: 'Siyah',
          ),
        ];
      },
      write: (call) async {
        final args = call.arguments as Map;
        expect(args['sql'], contains('DELETE FROM clothes'));
        expect(args['arguments'], [1, 7]);
        deleted = true;
        return 1;
      },
    );
    await tester.pumpWidget(const MaterialApp(home: HomeScreen(userId: 7)));
    await tester.pumpAndSettle();
    for (final (label, option) in [
      ('Tüm kategoriler', 'Üst giyim'),
      ('Tüm renkler', 'Beyaz'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Kıyafet işlemleri'));
    await tester.pumpAndSettle();
    for (var step = 0; step < 2; step++) {
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
    }
    expect(deleted, isTrue);
    expect(find.text('Tüm renkler'), findsOneWidget);
    expect(find.text('Siyah kazak'), findsOneWidget);
    expect(find.text('Siyah etek'), findsNothing);
  });

  testWidgets('Silme onayından vazgeçince kıyafet korunur', (tester) async {
    var writes = 0;
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('AS outfitName')) return [];
        expect(values, [7]);
        return [
          _clothing(
            id: 1,
            name: 'Deneme gömleği',
            category: 'Üst giyim',
            colorId: 1,
            colorName: 'Beyaz',
          ),
        ];
      },
      write: (call) async {
        writes++;
        return 1;
      },
    );

    await tester.pumpWidget(const MaterialApp(home: HomeScreen(userId: 7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kıyafet işlemleri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Kıyafeti sil'), findsOneWidget);

    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('Deneme gömleği'), findsOneWidget);
    expect(writes, 0);
  });

  testWidgets('Gardıroba dönünce günlük öneri güncellenir', (tester) async {
    var saved = false;
    _mockSqlite(
      query: (sql, values) {
        if (!sql.contains('AS outfitName')) return [];
        expect(values, [DateTime.now().toIso8601String().split('T').first, 7]);
        expect(sql, contains('WHERE isWorn = 1'));
        if (!saved) return [];
        return [
          {
            'outfitId': 12,
            'outfitName': 'Yeni kombin',
            'clothingName': 'Kazak',
            'season': 'Kış',
          },
        ];
      },
    );

    Future<void> selectTab(int index) async {
      await tester.pumpWidget(
        MaterialApp(
          home: IndexedStack(
            index: index,
            children: [HomeScreen(userId: 7), const SizedBox()],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await selectTab(0);
    expect(find.textContaining('Öneri görmek için'), findsOneWidget);
    await selectTab(1);
    saved = true;
    await selectTab(0);
    expect(find.text('Yeni kombin'), findsOneWidget);
    expect(find.text('Kazak'), findsOneWidget);
  });

  for (final linked in [false, true]) {
    testWidgets(
      linked ? 'Kombindeki kıyafet korunur' : 'Silinen kıyafet listeden kalkar',
      (tester) async {
        var deleted = false;
        var attempts = 0;
        _mockSqlite(
          query: (sql, values) {
            if (deleted || sql.contains('AS outfitName')) return [];
            return [
              _clothing(
                id: 4,
                name: 'Kazak',
                category: 'Üst giyim',
                colorId: 1,
                colorName: 'Beyaz',
              ),
            ];
          },
          write: (call) async {
            final args = call.arguments as Map;
            expect(args['sql'], contains('id = ? AND userId = ?'));
            expect(args['sql'], contains('NOT EXISTS'));
            expect(args['sql'], contains('outfit_items'));
            expect(args['arguments'], [4, 7]);
            attempts++;
            deleted = !linked;
            return deleted ? 1 : 0;
          },
        );
        await tester.pumpWidget(const MaterialApp(home: HomeScreen(userId: 7)));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Kıyafet işlemleri'));
        await tester.pumpAndSettle();
        for (var step = 0; step < 2; step++) {
          await tester.tap(find.text('Sil'));
          await tester.pumpAndSettle();
        }
        expect(attempts, 1);
        expect(find.text('Kazak'), linked ? findsOneWidget : findsNothing);
        expect(
          find.text(
            linked
                ? 'Kıyafet bulunamadı veya bir kombinde kullanılıyor.'
                : 'Kıyafet silindi.',
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('Takvime dönünce kombin ve açık kullanım listesi yenilenir', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final today = DateTime.now().toIso8601String().split('T').first;
    var changed = false;
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('WITH worn_usage')) {
          return [
            {
              'name': changed ? 'Yeni kazak' : 'Eski kazak',
              'wearCount': 0,
              'lastWornDay': null,
            },
          ];
        }
        return [
          {
            'id': 11,
            'outfitId': 21,
            'date': today,
            'isWorn': 0,
            'outfitName': changed ? 'Yeni kombin' : 'Eski kombin',
          },
        ];
      },
    );

    Future<void> selectTab(int index) async {
      await tester.pumpWidget(
        MaterialApp(
          home: IndexedStack(
            index: index,
            children: [const SizedBox(), CalendarScreen(userId: 7)],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await selectTab(1);
    await tester.tap(find.text('Dolap Dedektifi'));
    await tester.pumpAndSettle();
    expect(find.text('Eski kombin'), findsOneWidget);
    await selectTab(0);
    changed = true;
    await selectTab(1);
    expect(find.text('Yeni kombin'), findsOneWidget);
    expect(find.text('Eski kombin'), findsNothing);
    await tester.tap(find.text('Hiç giyilmemiş kıyafetler'));
    await tester.pumpAndSettle();
    expect(find.text('Yeni kazak'), findsOneWidget);
  });

  testWidgets('Takvim sorgusu görünen haftaların tamamını kapsar', (
    tester,
  ) async {
    List<Object?>? range;
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('AS outfitName')) range = values;
        return [];
      },
    );
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen(userId: 7)));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final start = DateTime.parse(range![1] as String);
    final end = DateTime.parse(range![2] as String);
    expect(range!.first, 7);
    expect(start.weekday, DateTime.monday);
    expect(end.weekday, DateTime.monday);
    expect(start.isAfter(DateTime(now.year, now.month)), isFalse);
    expect(end.isAfter(DateTime(now.year, now.month + 1, 0)), isTrue);
    expect(DateTime(start.year, start.month, start.day + 7).month, now.month);
    expect(DateTime(end.year, end.month, end.day - 7).month, now.month);
  });

  testWidgets('Bugünkü kombin giyildi olarak işaretlenebilir', (tester) async {
    final today = DateTime.now().toIso8601String().split('T').first;
    var isWorn = 0;
    _mockSqlite(
      query: (sql, values) {
        expect(sql, contains('outfits.userId = ?'));
        expect(values.first, 7);
        return [
          {
            'id': 11,
            'outfitId': 21,
            'date': today,
            'isWorn': isWorn,
            'outfitName': 'Deneme kombini',
          },
        ];
      },
      write: (call) async {
        expect(call.method, 'update');
        final arguments = call.arguments as Map<Object?, Object?>;
        expect(arguments['sql'], contains('UPDATE calendar_entries'));
        expect(arguments['arguments'], [1, 11, 21, today, 0, 0, today, 7]);
        isWorn = 1;
        return 1;
      },
    );

    await tester.pumpWidget(const MaterialApp(home: CalendarScreen(userId: 7)));
    await tester.pumpAndSettle();
    final menu = find.byTooltip('Takvim kaydı işlemleri');
    await tester.ensureVisible(menu);
    expect(find.text('Planlandı'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giyildi olarak işaretle'));
    await tester.pumpAndSettle();

    expect(find.text('Giyildi'), findsOneWidget);
    expect(isWorn, 1);
  });

  testWidgets('Tekrar uyarısında vazgeçince takvim kaydı eklenmez', (
    tester,
  ) async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final yesterdayKey = yesterday.toIso8601String().split('T').first;
    var writes = 0;
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('AS wornDay')) {
          expect(sql, contains('piece.userId <> outfits.userId'));
          expect(values.take(2), [21, 7]);
          return [
            {'wornDay': yesterdayKey},
          ];
        }
        if (sql.contains('FROM outfits')) {
          expect(values, [7]);
          return [
            {'id': 21, 'name': 'Deneme kombini'},
          ];
        }
        expect(sql, contains('FROM calendar_entries'));
        return [];
      },
      write: (call) async {
        writes++;
        return null;
      },
    );
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen(userId: 7)));
    await tester.pumpAndSettle();
    final add = find.text('Kombin ekle');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deneme kombini'));
    await tester.pumpAndSettle();

    expect(find.text('Bu kombin yakın zamanda giyildi'), findsOneWidget);
    final displayedDate = yesterdayKey.split('-').reversed.join('.');
    expect(find.textContaining(displayedDate), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('Bu gün için kombin kaydı yok.'), findsOneWidget);
    expect(writes, 0);
  });

  testWidgets('Giyim geçmişi yalnızca silme onayından sonra değişir', (
    tester,
  ) async {
    final today = DateTime.now().toIso8601String().split('T').first;
    var deleted = false;
    _mockSqlite(
      query: (sql, values) => [
        if (!deleted)
          {
            'id': 11,
            'outfitId': 21,
            'date': today,
            'isWorn': 1,
            'outfitName': 'Geçmiş kombin',
          },
      ],
      write: (call) async {
        final args = call.arguments as Map;
        expect(args['sql'], contains('DELETE FROM calendar_entries'));
        expect(args['arguments'], [11, 21, today, 1, 7]);
        deleted = true;
        return 1;
      },
    );
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen(userId: 7)));
    await tester.pumpAndSettle();
    for (final action in ['Vazgeç', 'Sil']) {
      final menu = find.byTooltip('Takvim kaydı işlemleri');
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.text('Kombini değiştir'), findsNothing);
      await tester.tap(find.text('Kaydı sil'));
      await tester.pumpAndSettle();
      expect(find.textContaining('giyim geçmişinden'), findsOneWidget);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(deleted, action == 'Sil');
    }
    expect(find.text('Geçmiş kombin'), findsNothing);
    expect(find.text('Bu gün için kombin kaydı yok.'), findsOneWidget);
  });

  testWidgets('Giyilmiş kombinde tek parça yenileme önerisi gösterilir', (
    tester,
  ) async {
    final today = DateTime.now().toIso8601String().split('T').first;
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('WITH original_parts')) {
          expect(values, [11, 7, today, 7, today, 7, today, 30]);
          expect(
            'piece.userId <> outfits.userId'.allMatches(sql),
            hasLength(2),
          );
          return [
            {'outgoingName': 'Siyah pantolon', 'incomingName': 'Bej pantolon'},
          ];
        }
        return [
          {
            'id': 11,
            'outfitId': 21,
            'date': today,
            'isWorn': 1,
            'outfitName': 'Deneme kombini',
          },
        ];
      },
    );

    await tester.pumpWidget(const MaterialApp(home: CalendarScreen(userId: 7)));
    await tester.pumpAndSettle();
    final menu = find.byTooltip('Takvim kaydı işlemleri');
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kombini yenile'));
    await tester.pumpAndSettle();

    expect(find.text('Tek parça değişikliği'), findsOneWidget);
    expect(
      find.textContaining('“Siyah pantolon” yerine “Bej pantolon”'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Planlanan kombin değiştirilince aynı günde yeni kombin görünür',
    (tester) async {
      final today = DateTime.now().toIso8601String().split('T').first;
      var outfitId = 21;
      _mockSqlite(
        query: (sql, values) {
          if (sql.contains('AS wornDay')) {
            expect(values.take(2), [22, 7]);
            return [];
          }
          if (sql.contains('FROM outfits')) {
            expect(sql, contains('piece.id IS NULL'));
            expect(values, [7, 21]);
            return [
              {'id': 22, 'name': 'Yeni kombin'},
            ];
          }
          expect(sql, contains('FROM calendar_entries'));
          return [
            {
              'id': 11,
              'outfitId': outfitId,
              'date': today,
              'isWorn': 0,
              'outfitName': outfitId == 21 ? 'Eski kombin' : 'Yeni kombin',
            },
          ];
        },
        write: (call) async {
          expect(call.method, 'update');
          final arguments = call.arguments as Map<Object?, Object?>;
          expect(arguments['sql'], contains('SET outfitId = ?'));
          expect(arguments['arguments'], [22, 11, 21, today, 7, 22, 7, 22]);
          outfitId = 22;
          return 1;
        },
      );

      await tester.pumpWidget(
        const MaterialApp(home: CalendarScreen(userId: 7)),
      );
      await tester.pumpAndSettle();
      final menu = find.byTooltip('Takvim kaydı işlemleri');
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kombini değiştir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yeni kombin'));
      await tester.pumpAndSettle();

      expect(find.text('Eski kombin'), findsNothing);
      expect(find.text('Yeni kombin'), findsOneWidget);
      expect(find.text('Planlandı'), findsOneWidget);
      expect(outfitId, 22);
    },
  );

  testWidgets('Dolap Dedektifi üç kullanım grubunu gösterir', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    final midnight = DateTime.utc(now.year, now.month, now.day);
    final today = midnight.toIso8601String().split('T').first;
    final cutoff = midnight
        .subtract(const Duration(days: 30))
        .toIso8601String()
        .split('T')
        .first;
    _mockSqlite(
      query: (sql, values) {
        if (sql.contains('WITH worn_usage')) {
          expect(values, [7, today, 7]);
          expect(sql, contains('piece.userId <> outfits.userId'));
          expect(sql, contains('piece.id IS NULL'));
          return [
            {
              'name': 'Sık giyilen gömlek',
              'wearCount': 3,
              'lastWornDay': today,
            },
            {'name': 'Eski ceket', 'wearCount': 1, 'lastWornDay': cutoff},
            {'name': 'Yeni pantolon', 'wearCount': 0, 'lastWornDay': null},
          ];
        }
        expect(sql, contains('FROM calendar_entries'));
        return [];
      },
    );

    await tester.pumpWidget(const MaterialApp(home: CalendarScreen(userId: 7)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dolap Dedektifi'));
    await tester.pumpAndSettle();

    final sections = {
      'En çok giyilenler': 'Sık giyilen gömlek',
      'Hiç giyilmemiş kıyafetler': 'Yeni pantolon',
      '30 gündür veya daha uzun süredir giyilmeyenler': 'Eski ceket',
    };
    for (final section in sections.entries) {
      final title = find.text(section.key);
      await tester.ensureVisible(title);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.text(section.value), findsOneWidget);
      await tester.tap(title);
      await tester.pumpAndSettle();
    }
  });
}
