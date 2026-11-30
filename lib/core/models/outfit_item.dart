class OutfitItem {
  final int? id;
  final int outfitId;
  final int clothingId;

  OutfitItem({
    this.id,
    required this.outfitId,
    required this.clothingId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'outfitId': outfitId,
      'clothingId': clothingId,
    };
  }

  factory OutfitItem.fromMap(Map<String, dynamic> map) {
    return OutfitItem(
      id: map['id'] as int?,
      outfitId: map['outfitId'] as int,
      clothingId: map['clothingId'] as int,
    );
  }
}