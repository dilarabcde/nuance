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
    final suggestions = <OutfitSuggestion>[];

    for (final top in tops) {
      for (final bottom in bottoms) {
        if (!_areColorsCompatible(top, bottom)) {
          continue;
        }

        suggestions.add(_completeCombination([top, bottom], userClothes));
      }
    }

    for (final dress in dresses) {
      suggestions.add(_completeCombination([dress], userClothes));
    }

    suggestions.sort((a, b) => b.score.compareTo(a.score));
    return suggestions.take(limit).toList();
  }

  OutfitSuggestion _completeCombination(
    List<Clothing> baseClothes,
    List<Clothing> wardrobe,
  ) {
    var combination = List<Clothing>.from(baseClothes);
    var score = 0;
    for (var firstIndex = 0; firstIndex < baseClothes.length; firstIndex++) {
      for (
        var secondIndex = firstIndex + 1;
        secondIndex < baseClothes.length;
        secondIndex++
      ) {
        score += _pairScore(baseClothes[firstIndex], baseClothes[secondIndex]);
      }
    }

    // Complete the base outfit in a stable order. Each new item must match
    // every item already selected, so color compatibility remains pairwise.
    const optionalCategories = ['ayakkabı', 'dış giyim', 'çanta', 'aksesuar'];
    for (final category in optionalCategories) {
      final candidates = _clothesInCategory(wardrobe, category)
          .where((item) => !combination.contains(item))
          .where((item) => _areCompatibleWithAll(item, combination))
          .toList();
      if (candidates.isEmpty) {
        continue;
      }

      final selected = _bestMatchingClothing(candidates, combination);
      score += _scoreAgainstSelection(selected, combination);
      combination = [...combination, selected];
    }

    return OutfitSuggestion(clothes: combination, score: score);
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
