typedef DailyOutfit = ({String name, List<String> pieces});

// Satırlar kombin ve parça kimliğine göre sıralı gelir.
DailyOutfit? selectDailyOutfit(List<Map<String, Object?>> rows, DateTime now) {
  if (rows.isEmpty) return null;
  final today = DateTime.utc(now.year, now.month, now.day);
  final season = switch (today.month) {
    3 || 4 || 5 => 'İlkbahar',
    6 || 7 || 8 => 'Yaz',
    9 || 10 || 11 => 'Sonbahar',
    _ => 'Kış',
  };
  // Bugünü de sayınca son 7 gün için 6 gün geri gidiyorum.
  final cutoff = today.subtract(const Duration(days: 6));
  // Sorguda her parça ayrı satırda. Aynı kombinin parçalarını bir araya topluyorum.
  final groups = <int, List<Map<String, Object?>>>{};
  for (final row in rows) {
    groups.putIfAbsent(row['outfitId'] as int, () => []).add(row);
  }

  final candidates = <DailyOutfit>[];
  var bestScore = -1.0;
  var bestRecent = true;
  for (final parts in groups.values) {
    final matching = parts.where((part) {
      final value = part['season'];
      return value == season || value == 'Dört mevsim';
    }).length;
    final lastDay = parts.first['lastWornDay'] as String?;
    final worn = lastDay == null
        ? null
        : DateTime.tryParse('${lastDay}T00:00:00Z');
    final recent =
        worn != null && !worn.isBefore(cutoff) && !worn.isAfter(today);

    // Mevsime uyan parça oranı öncelikli. Eşitlikte tekrarları azalt.
    final score = matching / parts.length;
    if (score < bestScore || (score == bestScore && recent && !bestRecent)) {
      continue;
    }
    if (score > bestScore || (bestRecent && !recent)) {
      candidates.clear();
      bestScore = score;
      bestRecent = recent;
    }
    candidates.add((
      name: parts.first['outfitName'] as String,
      pieces: [for (final part in parts) part['clothingName'] as String],
    ));
  }
  // Puan ve yakın zamanda giyilme durumu eşitse gün sayısına göre sırayla seçiyorum.
  final dayIndex = today.difference(DateTime.utc(1970)).inDays;
  return candidates[dayIndex % candidates.length];
}
