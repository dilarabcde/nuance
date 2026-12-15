import 'package:flutter_test/flutter_test.dart';
import 'package:nuance/features/wardrobe/services/daily_outfit.dart';

Map<String, Object?> piece(int id, String season, [String? worn]) => {
  'outfitId': id,
  'outfitName': 'Kombin $id',
  'clothingName': season,
  'season': season,
  'lastWornDay': worn,
};

void main() {
  final today = DateTime(2026, 12, 15);
  test('Kayıt yoksa öneri yoktur', () {
    expect(selectDailyOutfit([], today), isNull);
  });

  test('Mevsim uyumu parça sayısına göre değil orana göre hesaplanır', () {
    final result = selectDailyOutfit([
      piece(1, 'Kış'),
      piece(1, 'Kış'),
      piece(1, 'Yaz'),
      piece(2, 'Kış', '2026-12-15'),
      piece(2, 'Dört mevsim', '2026-12-15'),
    ], today);
    expect(result?.pieces, ['Kış', 'Dört mevsim']);
  });

  test('Bugün ve önceki altı gün tekrar sayılır, yedi gün önce sayılmaz', () {
    for (final day in ['2026-12-09', '2026-12-15']) {
      for (final recentId in [1, 2]) {
        final rows = [
          for (final id in [1, 2])
            piece(id, 'Kış', id == recentId ? day : '2026-12-08'),
        ];
        expect(selectDailyOutfit(rows, today)?.name, 'Kombin ${3 - recentId}');
      }
    }
  });

  test('Tümü yakın zamanda giyildiyse aynı gün aynı öneri gösterilir', () {
    final rows = [piece(1, 'Kış', '2026-12-14'), piece(2, 'Kış', '2026-12-13')];
    final first = selectDailyOutfit(rows, today);
    expect(first, isNotNull);
    expect(
      selectDailyOutfit(rows, DateTime(2026, 12, 15, 23))?.name,
      first!.name,
    );
    expect(
      selectDailyOutfit(rows, DateTime(2026, 12, 16))?.name,
      isNot(first.name),
    );
  });

  test('Mevsim geçişlerinde Türkiye takvimi kullanılır', () {
    const seasons = ['İlkbahar', 'Yaz', 'Sonbahar', 'Kış'];
    final rows = [for (var i = 0; i < 4; i++) piece(i, seasons[i])];
    for (var i = 0; i < 4; i++) {
      final date = DateTime(2026, (i + 1) * 3);
      expect(selectDailyOutfit(rows, date)?.pieces, [seasons[i]]);
    }
  });
}
