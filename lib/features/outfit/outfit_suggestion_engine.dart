import '../../core/models/clothing.dart';
import '../../core/models/color_compatibility.dart';

bool areColorsCompatible(
  int firstColorId,
  int secondColorId,
  List<ColorCompatibility> compatibilityRules,
) {
  if (firstColorId == secondColorId) {
    return true;
  }

  return compatibilityRules.any(
    (rule) =>
        rule.colorId == firstColorId &&
            rule.compatibleColorId == secondColorId ||
        rule.colorId == secondColorId && rule.compatibleColorId == firstColorId,
  );
}

class OutfitSuggestion {
  const OutfitSuggestion({required this.clothes, required this.score});

  final List<Clothing> clothes;
  final int score;
}

class OutfitSuggestionEngine {
  const OutfitSuggestionEngine({required this.compatibilityRules});

  final List<ColorCompatibility> compatibilityRules;

  List<OutfitSuggestion> suggest({
    required int userId,
    required List<Clothing> clothes,
    int limit = 5,
  }) {
    final userClothes = clothes
        .where((clothing) => clothing.userId == userId)
        .toList();
    final tops = _clothesInCategory(userClothes, 'üst giyim');
    final bottoms = _clothesInCategory(userClothes, 'alt giyim');
    final dresses = _clothesInCategory(userClothes, 'elbise');
    final shoes = _clothesInCategory(userClothes, 'ayakkabı');
    final suggestions = <OutfitSuggestion>[];

    for (final top in tops) {
      for (final bottom in bottoms) {
        if (!_areColorsCompatible(top, bottom)) {
          continue;
        }

        var combination = <Clothing>[top, bottom];
        var score = _pairScore(top, bottom);
        final compatibleShoes = shoes
            .where((shoe) => _areCompatibleWithAll(shoe, combination))
            .toList();

        if (compatibleShoes.isNotEmpty) {
          final shoe = _bestMatchingClothing(compatibleShoes, combination);
          combination = [...combination, shoe];
          score += _pairScore(top, shoe) + _pairScore(bottom, shoe);
        }

        suggestions.add(OutfitSuggestion(clothes: combination, score: score));
      }
    }

    for (final dress in dresses) {
      var combination = <Clothing>[dress];
      var score = 0;
      final compatibleShoes = shoes
          .where((shoe) => _areCompatibleWithAll(shoe, combination))
          .toList();

      if (compatibleShoes.isNotEmpty) {
        final shoe = _bestMatchingClothing(compatibleShoes, combination);
        combination = [...combination, shoe];
        score += _pairScore(dress, shoe);
      }

      suggestions.add(OutfitSuggestion(clothes: combination, score: score));
    }

    suggestions.sort((a, b) => b.score.compareTo(a.score));
    return suggestions.take(limit).toList();
  }

  List<Clothing> _clothesInCategory(List<Clothing> clothes, String category) {
    return clothes
        .where(
          (clothing) =>
              clothing.category.trim().toLowerCase() == category.toLowerCase(),
        )
        .toList();
  }

  bool _areCompatibleWithAll(Clothing clothing, List<Clothing> others) {
    return others.every((other) => _areColorsCompatible(clothing, other));
  }

  Clothing _bestMatchingClothing(
    List<Clothing> candidates,
    List<Clothing> selected,
  ) {
    return candidates.reduce((best, candidate) {
      final bestScore = _scoreAgainstSelection(best, selected);
      final candidateScore = _scoreAgainstSelection(candidate, selected);
      return candidateScore > bestScore ? candidate : best;
    });
  }

  int _scoreAgainstSelection(Clothing clothing, List<Clothing> selected) {
    return selected.fold(
      0,
      (score, selectedClothing) =>
          score + _pairScore(clothing, selectedClothing),
    );
  }

  bool _areColorsCompatible(Clothing first, Clothing second) {
    return areColorsCompatible(
      first.colorId,
      second.colorId,
      compatibilityRules,
    );
  }

  int _pairScore(Clothing first, Clothing second) {
    var score = 10;
    if (first.season.trim().toLowerCase() ==
        second.season.trim().toLowerCase()) {
      score += 2;
    }
    if (first.style.trim().toLowerCase() == second.style.trim().toLowerCase()) {
      score += 2;
    }
    return score;
  }
}
