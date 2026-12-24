import 'package:material_ui/material_ui.dart';

import '../../core/database/database_helper.dart';
import 'services/daily_outfit.dart';

class DailyOutfitCard extends StatefulWidget {
  const DailyOutfitCard({super.key, required this.userId});

  final int userId;

  @override
  State<DailyOutfitCard> createState() => _DailyOutfitCardState();
}

class _DailyOutfitCardState extends State<DailyOutfitCard> {
  late var _outfit = _loadOutfit();

  Future<DailyOutfit?> _loadOutfit() async {
    final database = await DatabaseHelper.instance.database;
    final now = DateTime.now();
    // Her kombin için son giyildiği tarihi buluyorum. Hiç giyilmediyse tarih boş kalıyor.
    final rows = await database.rawQuery(
      '''
      SELECT outfits.id AS outfitId, outfits.name AS outfitName,
             clothes.name AS clothingName, clothes.season,
             history.lastWornDay
      FROM outfits
      JOIN outfit_items ON outfit_items.outfitId = outfits.id
      JOIN clothes ON clothes.id = outfit_items.clothingId
      LEFT JOIN (
        SELECT outfitId, MAX(substr(date, 1, 10)) AS lastWornDay
        FROM calendar_entries
        WHERE isWorn = 1 AND substr(date, 1, 10) <= ?
        GROUP BY outfitId
      ) AS history ON history.outfitId = outfits.id
      WHERE outfits.userId = ?
        AND NOT EXISTS (
          SELECT 1 FROM outfit_items AS linked
          LEFT JOIN clothes AS piece ON piece.id = linked.clothingId
          WHERE linked.outfitId = outfits.id
            AND (piece.id IS NULL OR piece.userId <> outfits.userId)
        )
      ORDER BY outfits.id, outfit_items.id
      ''',
      [now.toIso8601String().split('T').first, widget.userId],
    );
    return selectDailyOutfit(rows, now);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DailyOutfit?>(
      future: _outfit,
      builder: (context, snapshot) {
        final outfit = snapshot.data;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Günün kombin önerisi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                if (snapshot.connectionState != ConnectionState.done)
                  const Text('Öneri yükleniyor…')
                else if (snapshot.hasError)
                  TextButton(
                    onPressed: () => setState(() => _outfit = _loadOutfit()),
                    child: const Text('Öneriyi tekrar yükle'),
                  )
                else if (outfit == null)
                  const Text(
                    'Öneri görmek için Kombin Stüdyosu’nda bir kombin kaydet.',
                  )
                else ...[
                  Text(outfit.name),
                  Text(outfit.pieces.join(' · ')),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
