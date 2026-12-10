import 'package:material_ui/material_ui.dart';

import '../../core/database/database_helper.dart';
import 'wardrobe_detective.dart';

typedef _Replacement = ({String outgoing, String incoming});

class OutfitRefreshDialog extends StatefulWidget {
  const OutfitRefreshDialog({
    super.key,
    required this.userId,
    required this.entryId,
    required this.outfitName,
  });

  final int userId;
  final int entryId;
  final String outfitName;

  @override
  State<OutfitRefreshDialog> createState() => _OutfitRefreshDialogState();
}

class _OutfitRefreshDialogState extends State<OutfitRefreshDialog> {
  late final _replacement = _loadReplacement();

  Future<_Replacement?> _loadReplacement() async {
    final database = await DatabaseHelper.instance.database;
    final today = DateUtils.dateOnly(DateTime.now())
        .toIso8601String()
        .split('T')
        .first;
    final rows = await database.rawQuery(
      '''
      WITH original_parts AS (
        SELECT clothes.*
        FROM calendar_entries
        JOIN outfits ON outfits.id = calendar_entries.outfitId
        JOIN outfit_items ON outfit_items.outfitId = outfits.id
        JOIN clothes ON clothes.id = outfit_items.clothingId
        WHERE calendar_entries.id = ? AND outfits.userId = ?
          AND calendar_entries.isWorn = 1
          AND substr(calendar_entries.date, 1, 10) <= ?
      ),
      last_worn AS (
        SELECT outfit_items.clothingId,
               MAX(substr(calendar_entries.date, 1, 10)) AS wornDay
        FROM calendar_entries
        JOIN outfits ON outfits.id = calendar_entries.outfitId
        JOIN outfit_items ON outfit_items.outfitId = outfits.id
        WHERE outfits.userId = ? AND calendar_entries.isWorn = 1
          AND substr(calendar_entries.date, 1, 10) <= ?
        GROUP BY outfit_items.clothingId
      )
      SELECT outgoing.name AS outgoingName, candidate.name AS incomingName
      FROM original_parts AS outgoing
      JOIN clothes AS candidate ON candidate.category = outgoing.category
      LEFT JOIN last_worn ON last_worn.clothingId = candidate.id
      WHERE candidate.userId = ?
        AND NOT EXISTS (
          SELECT 1 FROM original_parts WHERE userId <> candidate.userId
        )
        AND NOT EXISTS (
          SELECT 1 FROM original_parts WHERE id = candidate.id
        )
        AND (last_worn.wornDay IS NULL
          OR last_worn.wornDay <= date(?, '-' || ? || ' days'))
        AND NOT EXISTS (
          SELECT 1 FROM original_parts AS kept
          WHERE kept.id <> outgoing.id AND kept.colorId <> candidate.colorId
            AND NOT EXISTS (
              SELECT 1 FROM color_compatibility
              WHERE colorId = kept.colorId
                AND compatibleColorId = candidate.colorId
            )
        )
      ORDER BY last_worn.wornDay IS NOT NULL, last_worn.wornDay,
               candidate.id, outgoing.id
      LIMIT 1
      ''',
      [
        widget.entryId,
        widget.userId,
        today,
        widget.userId,
        today,
        widget.userId,
        today,
        wardrobeInactivityDays,
      ],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return (
      outgoing: row['outgoingName'] as String,
      incoming: row['incomingName'] as String,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tek parça değişikliği'),
      scrollable: true,
      content: FutureBuilder<_Replacement?>(
        future: _replacement,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Text('Öneri aranıyor…');
          }
          if (snapshot.hasError) return const Text('Öneri yüklenemedi.');
          final replacement = snapshot.data;
          if (replacement == null) {
            return const Text(
              'Bu kombin için renk uyumu olan bir yedek parça bulunamadı.',
            );
          }
          return Text(
            '“${widget.outfitName}” kombininde “${replacement.outgoing}” '
            'yerine “${replacement.incoming}” kullanabilirsin.',
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}
