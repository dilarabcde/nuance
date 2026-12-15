import '../../core/models/clothing.dart';
import '../../core/models/color_compatibility.dart';
import '../outfit/outfit_suggestion_engine.dart';

/// Selects wardrobe outfit suggestions that relate to scanned colors.
class ColorOutfitSuggester {
  const ColorOutfitSuggester();

  bool matchesSaved({
    required Iterable<int> outfitColors,
    required Set<int> compatibleColors,
    required int scanCount,
  }) {
    if (scanCount == 0 || outfitColors.isEmpty) return false;
    return scanCount > 1
        ? outfitColors.every(compatibleColors.contains)
        : outfitColors.any(compatibleColors.contains);
  }

  List<OutfitSuggestion> suggest({
    required int userId,
    required List<Clothing> clothes,
    required Iterable<int> scannedColorIds,
    required Iterable<int> compatibleColorIds,
    required List<ColorCompatibility> compatibilityRules,
    int limit = 5,
  }) {
    if (limit <= 0) return const [];

    final scans = scannedColorIds.toList();
    if (scans.isEmpty) return const [];
    final common = compatibleColorIds.toSet();
    final multiple = scans.length > 1;
    if (multiple && common.isEmpty) return const [];
    // Uygun olmayan bir ayakkabı, geçerli bir üst-alt çiftini elemesin.
    final eligible = multiple
        ? clothes.where((item) => common.contains(item.colorId)).toList()
        : clothes;
    final targetColorIds = <int>{...scans, ...common};

    // Every outfit returned by the existing engine uses at most a top-bottom
    // pair or one dress, with optional shoes. This bound asks it for all
    // possible candidates before this class filters them by scanned color.
    final candidateLimit = eligible.length * eligible.length + eligible.length;
    final candidates = OutfitSuggestionEngine(
      compatibilityRules: compatibilityRules,
    ).suggest(userId: userId, clothes: eligible, limit: candidateLimit);

    return candidates
        .where(
          (suggestion) => suggestion.clothes.any(
            (clothing) => targetColorIds.contains(clothing.colorId),
          ),
        )
        .take(limit)
        .toList(growable: false);
  }
}
