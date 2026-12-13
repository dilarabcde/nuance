import '../../core/models/clothing.dart';
import '../../core/models/color_compatibility.dart';
import '../outfit/outfit_suggestion_engine.dart';

/// Selects wardrobe outfit suggestions that relate to scanned colors.
class ColorOutfitSuggester {
  const ColorOutfitSuggester();

  List<OutfitSuggestion> suggest({
    required int userId,
    required List<Clothing> clothes,
    required Iterable<int> scannedColorIds,
    required Iterable<int> compatibleColorIds,
    required List<ColorCompatibility> compatibilityRules,
    int limit = 5,
  }) {
    if (limit <= 0) return const [];

    final targetColorIds = <int>{...scannedColorIds, ...compatibleColorIds};
    if (targetColorIds.isEmpty) return const [];

    // Every outfit returned by the existing engine uses at most a top-bottom
    // pair or one dress, with optional shoes. This bound asks it for all
    // possible candidates before this class filters them by scanned color.
    final candidateLimit = clothes.length * clothes.length + clothes.length;
    final candidates = OutfitSuggestionEngine(
      compatibilityRules: compatibilityRules,
    ).suggest(userId: userId, clothes: clothes, limit: candidateLimit);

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
