import 'package:material_ui/material_ui.dart';

import '../../core/database/database_helper.dart';

typedef _DailyOutfit = ({String name, List<String> pieces});

class DailyOutfitCard extends StatefulWidget {
  const DailyOutfitCard({super.key, required this.userId});

  final int userId;

  @override
  State<DailyOutfitCard> createState() => _DailyOutfitCardState();
}

class _DailyOutfitCardState extends State<DailyOutfitCard> {
  late var _outfit = _loadOutfit();

  Future<_DailyOutfit?> _loadOutfit() async {
    final database = await DatabaseHelper.instance.database;
    final rows = await database.rawQuery(
      '''
      SELECT outfits.id AS outfitId, outfits.name AS outfitName,
             clothes.name AS clothingName
      FROM outfits
      JOIN outfit_items ON outfit_items.outfitId = outfits.id
      JOIN clothes ON clothes.id = outfit_items.clothingId
      WHERE outfits.userId = ?
        AND NOT EXISTS (
          SELECT 1 FROM outfit_items AS linked
          LEFT JOIN clothes AS piece ON piece.id = linked.clothingId
          WHERE linked.outfitId = outfits.id
            AND (piece.id IS NULL OR piece.userId <> outfits.userId)
        )
      ORDER BY outfits.id, outfit_items.id
      ''',
      [widget.userId],
    );
    if (rows.isEmpty) return null;

    final outfits = <int, _DailyOutfit>{};
    for (final row in rows) {
      final outfit = outfits.putIfAbsent(
        row['outfitId'] as int,
        () => (name: row['outfitName'] as String, pieces: <String>[]),
      );
      outfit.pieces.add(row['clothingName'] as String);
    }

    final now = DateTime.now();
    final dayIndex = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(1970)).inDays;
    return outfits.values.elementAt(dayIndex % outfits.length);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DailyOutfit?>(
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
