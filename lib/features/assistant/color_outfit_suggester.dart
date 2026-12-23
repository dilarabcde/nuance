import '../../core/models/clothing.dart';
import '../../core/models/color_compatibility.dart';
import '../outfit/outfit_suggestion_engine.dart';

/// Taranan renklere uygun gardırop ve kombin önerilerini seçer.
class ColorOutfitSuggester {
  const ColorOutfitSuggester();

  bool matchesSaved({
    required Iterable<int> outfitColors,
    required Set<int> compatibleColors,
    required int scanCount,
  }) {
    if (scanCount == 0 || outfitColors.isEmpty) return false;
    // Birden fazla renk tarandıysa kombindeki her rengin ortak kümeye uyması gerekir.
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
    // Bir ayakkabı uymuyor diye uygun üst-alt çiftini baştan elememek için
    // çoklu taramada adayları önce ortak uyum renklerine göre daraltıyorum.
    final eligible = multiple
        ? clothes.where((item) => common.contains(item.colorId)).toList()
        : clothes;
    final targetColorIds = <int>{...scans, ...common};

    // Kombin motorunun üretebileceği adayları alıp sonra taranan renge göre süzüyorum.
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
