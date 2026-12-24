import 'package:material_ui/material_ui.dart';

import '../../core/database/database_helper.dart';
import 'services/worn_outfit.dart';

const wardrobeInactivityDays = 30;

typedef _ClothingUsage = ({String name, int count, String? lastWornDay});

class WardrobeDetective extends StatefulWidget {
  const WardrobeDetective({super.key, required this.userId});

  final int userId;

  @override
  State<WardrobeDetective> createState() => _WardrobeDetectiveState();
}

class _WardrobeDetectiveState extends State<WardrobeDetective> {
  late var _usage = _loadUsage();

  Future<List<_ClothingUsage>> _loadUsage() async {
    final database = await DatabaseHelper.instance.database;
    final today = DateUtils.dateOnly(DateTime.now())
        .toIso8601String()
        .split('T')
        .first;
    // Her kıyafet için kaç kez ve en son ne zaman giyildiğini buluyorum.
    // LEFT JOIN sayesinde hiç giyilmeyenler de listede kalıyor.
    final rows = await database.rawQuery(
      '''
      WITH worn_usage AS (
        SELECT outfit_items.clothingId,
               COUNT(DISTINCT calendar_entries.id) AS wearCount,
               MAX(substr(calendar_entries.date, 1, 10)) AS lastWornDay
        FROM calendar_entries
        JOIN outfits ON outfits.id = calendar_entries.outfitId
        JOIN outfit_items ON outfit_items.outfitId = outfits.id
        WHERE $wornOutfitCondition
        GROUP BY outfit_items.clothingId
      )
      SELECT clothes.name, COALESCE(worn_usage.wearCount, 0) AS wearCount,
             worn_usage.lastWornDay
      FROM clothes
      LEFT JOIN worn_usage ON worn_usage.clothingId = clothes.id
      WHERE clothes.userId = ?
      ORDER BY wearCount DESC, clothes.name, clothes.id
      ''',
      [widget.userId, today, widget.userId],
    );
    return rows
        .map(
          (row) => (
            name: row['name'] as String,
            count: row['wearCount'] as int,
            lastWornDay: row['lastWornDay'] as String?,
          ),
        )
        .toList();
  }

  String _formatDay(String value) => value.split('-').reversed.join('.');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<_ClothingUsage>>(
      future: _usage,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return ListTile(
            title: const Text('Kullanım istatistikleri yüklenemedi.'),
            trailing: TextButton(
              onPressed: () => setState(() => _usage = _loadUsage()),
              child: const Text('Tekrar dene'),
            ),
          );
        }
        final usage = snapshot.requireData;
        if (usage.isEmpty) {
          return const ListTile(title: Text('Gardırobunda henüz kıyafet yok.'));
        }

        final now = DateTime.now();
        final cutoff = DateTime.utc(now.year, now.month, now.day)
            .subtract(const Duration(days: wardrobeInactivityDays))
            .toIso8601String()
            .split('T')
            .first;
        // Liste çoktan aza sıralı. İlk sırayı paylaşanların hepsini alıyorum.
        final mostWorn = usage.takeWhile(
          (item) => item.count > 0 && item.count == usage.first.count,
        );
        final neverWorn = usage.where((item) => item.count == 0);
        final inactive = usage.where((item) {
          final lastDay = item.lastWornDay;
          return lastDay != null && lastDay.compareTo(cutoff) <= 0;
        });

        return Column(
          children: [
            _section('En çok giyilenler', [
              for (final item in mostWorn)
                ListTile(
                  title: Text(item.name),
                  trailing: Text('${item.count} kez'),
                ),
            ]),
            _section('Hiç giyilmemiş kıyafetler', [
              for (final item in neverWorn) ListTile(title: Text(item.name)),
            ]),
            _section(
              '$wardrobeInactivityDays gündür veya daha uzun süredir giyilmeyenler',
              [
                for (final item in inactive)
                  ListTile(
                    title: Text(item.name),
                    subtitle: Text(
                      'Son giyilme: ${_formatDay(item.lastWornDay!)}',
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _section(String label, List<Widget> items) {
    return ExpansionTile(
      title: Text(label),
      subtitle: Text('${items.length} kıyafet'),
      children: items,
    );
  }
}
