// İlk iki parametre kullanıcı kimliği ve bugünün YYYY-MM-DD tarihidir.
// Eksik veya başka kullanıcıya ait tek bir parça bile varsa kombin sayılmaz.
// İleri tarihli planları yanlışlıkla giyildi işaretlense bile saymıyorum.
const wornOutfitCondition = '''
  outfits.userId = ? AND calendar_entries.isWorn = 1
  AND substr(calendar_entries.date, 1, 10) <= ?
  AND $validOutfitParts
''';

const validOutfitParts = '''
  EXISTS (SELECT 1 FROM outfit_items WHERE outfitId = outfits.id)
  AND NOT EXISTS (
    SELECT 1 FROM outfit_items AS linked
    LEFT JOIN clothes AS piece ON piece.id = linked.clothingId
    WHERE linked.outfitId = outfits.id
      AND (piece.id IS NULL OR piece.userId <> outfits.userId)
  )
''';
