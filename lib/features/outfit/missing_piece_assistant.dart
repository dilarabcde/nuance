import '../../core/models/clothing.dart';
import '../../core/models/color_compatibility.dart';
import 'outfit_suggestion_engine.dart';

class MissingPieceSuggestion {
  const MissingPieceSuggestion({
    required this.clothing,
    required this.wardrobeContribution,
  });

  final Clothing clothing;
  final int wardrobeContribution;
}

class ShoppingSuggestion {
  const ShoppingSuggestion({
    required this.category,
    required this.colorName,
    required this.wardrobeContribution,
  });

  final String category;
  final String colorName;
  final int wardrobeContribution;
  String get searchQuery => '$colorName $category';
}

class MissingPieceAssistant {
  const MissingPieceAssistant({required this.compatibilityRules});

  final List<ColorCompatibility> compatibilityRules;

  List<MissingPieceSuggestion> suggest({
    required int userId,
    required List<Clothing> selectedClothes,
    required List<Clothing> wardrobeClothes,
    int limit = 5,
  }) {
    if (selectedClothes.isEmpty) {
      return const [];
    }

    final selectedCategories = selectedClothes
        .map((clothing) => clothing.category.trim().toLowerCase())
        .toSet();
    final userClothes = wardrobeClothes
        .where((clothing) => clothing.userId == userId)
        .toList();
    final selectedIds = selectedClothes
        .where((clothing) => clothing.id != null)
        .map((clothing) => clothing.id)
        .toSet();
    final candidates = userClothes.where((clothing) {
      final category = clothing.category.trim().toLowerCase();
      final isAlreadySelected =
          clothing.id != null && selectedIds.contains(clothing.id);
      return !isAlreadySelected &&
          !selectedCategories.contains(category) &&
          selectedClothes.every(
            (selected) => areColorsCompatible(
              clothing.colorId,
              selected.colorId,
              compatibilityRules,
            ),
          );
    }).toList();

    final suggestions = candidates
        .map(
          (candidate) => MissingPieceSuggestion(
            clothing: candidate,
            wardrobeContribution: _countCandidateCombinations(
              candidate,
              userClothes,
            ),
          ),
        )
        .toList();
    suggestions.sort(
      (a, b) => b.wardrobeContribution.compareTo(a.wardrobeContribution),
    );
    return suggestions.take(limit).toList();
  }

  ShoppingSuggestion? suggestShopping({
    required int userId,
    required List<Clothing> selectedClothes,
    required List<Clothing> wardrobeClothes,
    required Map<int, String> colorNames,
  }) {
    if (selectedClothes.isEmpty ||
        selectedClothes.any((item) => item.userId != userId)) {
      return null;
    }

    final selectedCategories = selectedClothes
        .map((clothing) => clothing.category.trim().toLowerCase())
        .toSet();
    final missingCategory = _firstMissingCategory(selectedCategories);
    if (missingCategory == null) {
      return null;
    }

    final owned = wardrobeClothes
        .where((item) => item.userId == userId)
        .toList();
    final selectedColors = selectedClothes.map((item) => item.colorId).toSet();
    ShoppingSuggestion? best;
    for (final color in colorNames.entries) {
      final matchesAll = selectedColors.every(
        (id) => compatibilityRules.any(
          (rule) => rule.colorId == id && rule.compatibleColorId == color.key,
        ),
      );
      if (!matchesAll) continue;

      // Yalnızca hesaplama için kullanılır. Gardıroba kayıt eklenmez.
      final candidate = Clothing(
        userId: userId,
        name: color.value,
        category: missingCategory,
        colorId: color.key,
        imagePath: '',
        season: '',
        style: '',
        createdAt: '',
      );
      final count = _countCandidateCombinations(candidate, owned);
      if (best == null || count > best.wardrobeContribution) {
        best = ShoppingSuggestion(
          category: missingCategory,
          colorName: color.value,
          wardrobeContribution: count,
        );
      }
    }
    return best;
  }

  String? _firstMissingCategory(Set<String> selectedCategories) {
    final hasTop = selectedCategories.contains('üst giyim');
    final hasBottom = selectedCategories.contains('alt giyim');
    final hasDress = selectedCategories.contains('elbise');

    if (!hasTop && !hasDress && hasBottom) {
      return 'üst giyim';
    }
    if (!hasBottom && !hasDress && hasTop) {
      return 'alt giyim';
    }
    if (!selectedCategories.contains('ayakkabı')) {
      return 'ayakkabı';
    }
    if (!selectedCategories.contains('çanta')) {
      return 'çanta';
    }
    if (!selectedCategories.contains('aksesuar')) {
      return 'aksesuar';
    }
    if (!selectedCategories.contains('dış giyim')) {
      return 'dış giyim';
    }
    return null;
  }

  int _countCandidateCombinations(
    Clothing candidate,
    List<Clothing> wardrobeClothes,
  ) {
    final candidateCategory = candidate.category.trim().toLowerCase();
    final otherClothes = wardrobeClothes.where((clothing) {
      if (candidate.id != null) {
        return clothing.id != candidate.id;
      }
      return !identical(clothing, candidate);
    }).toList();

    var contribution = 0;
    if (candidateCategory == 'üst giyim') {
      for (final bottom in _clothesInCategory(otherClothes, 'alt giyim')) {
        contribution += _countWithBase(
          candidate,
          [candidate, bottom],
          otherClothes,
          candidateIsInBase: true,
        );
      }
    } else if (candidateCategory == 'alt giyim') {
      for (final top in _clothesInCategory(otherClothes, 'üst giyim')) {
        contribution += _countWithBase(
          candidate,
          [top, candidate],
          otherClothes,
          candidateIsInBase: true,
        );
      }
    } else if (candidateCategory == 'elbise') {
      contribution += _countWithBase(
        candidate,
        [candidate],
        otherClothes,
        candidateIsInBase: true,
      );
    } else {
      for (final top in _clothesInCategory(otherClothes, 'üst giyim')) {
        for (final bottom in _clothesInCategory(otherClothes, 'alt giyim')) {
          contribution += _countWithBase(
            candidate,
            [top, bottom],
            otherClothes,
            candidateIsInBase: false,
          );
        }
      }
      for (final dress in _clothesInCategory(otherClothes, 'elbise')) {
        contribution += _countWithBase(
          candidate,
          [dress],
          otherClothes,
          candidateIsInBase: false,
        );
      }
    }

    return contribution;
  }

  int _countWithBase(
    Clothing candidate,
    List<Clothing> baseClothes,
    List<Clothing> otherClothes, {
    required bool candidateIsInBase,
  }) {
    final selectedClothes = candidateIsInBase
        ? List<Clothing>.from(baseClothes)
        : [...baseClothes, candidate];
    if (!_arePairwiseCompatible(selectedClothes)) {
      return 0;
    }

    const optionalCategories = ['ayakkabı', 'çanta', 'aksesuar', 'dış giyim'];
    final candidateCategory = candidate.category.trim().toLowerCase();
    final selectableCategories = optionalCategories
        .where((category) => category != candidateCategory)
        .toList();
    return _countOptionalSelections(
      selectableCategories,
      0,
      selectedClothes,
      otherClothes,
    );
  }

  int _countOptionalSelections(
    List<String> categories,
    int categoryIndex,
    List<Clothing> selectedClothes,
    List<Clothing> otherClothes,
  ) {
    if (categoryIndex == categories.length) {
      return 1;
    }

    var count = _countOptionalSelections(
      categories,
      categoryIndex + 1,
      selectedClothes,
      otherClothes,
    );
    final category = categories[categoryIndex];
    final compatibleItems = _clothesInCategory(otherClothes, category).where(
      (clothing) => _arePairwiseCompatible([...selectedClothes, clothing]),
    );
    for (final clothing in compatibleItems) {
      count += _countOptionalSelections(categories, categoryIndex + 1, [
        ...selectedClothes,
        clothing,
      ], otherClothes);
    }
    return count;
  }

  bool _arePairwiseCompatible(List<Clothing> clothes) {
    for (var firstIndex = 0; firstIndex < clothes.length; firstIndex++) {
      for (
        var secondIndex = firstIndex + 1;
        secondIndex < clothes.length;
        secondIndex++
      ) {
        if (!areColorsCompatible(
          clothes[firstIndex].colorId,
          clothes[secondIndex].colorId,
          compatibilityRules,
        )) {
          return false;
        }
      }
    }
    return true;
  }

  List<Clothing> _clothesInCategory(List<Clothing> clothes, String category) {
    return clothes
        .where(
          (clothing) =>
              clothing.category.trim().toLowerCase() == category.toLowerCase(),
        )
        .toList();
  }
}
