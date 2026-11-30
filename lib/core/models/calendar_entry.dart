class CalendarEntry {
  final int? id;
  final int outfitId;
  final String date;
  final bool isWorn;

  CalendarEntry({
    this.id,
    required this.outfitId,
    required this.date,
    this.isWorn = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'outfitId': outfitId,
      'date': date,
      'isWorn': isWorn ? 1 : 0,
    };
  }

  factory CalendarEntry.fromMap(Map<String, dynamic> map) {
    return CalendarEntry(
      id: map['id'] as int?,
      outfitId: map['outfitId'] as int,
      date: map['date'] as String,
      isWorn: map['isWorn'] == 1,
    );
  }
}