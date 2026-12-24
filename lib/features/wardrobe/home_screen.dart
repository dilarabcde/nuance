import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/database/database_helper.dart';
import '../../core/models/clothing.dart';
import 'clothing_dialog.dart';
import 'daily_outfit_card.dart';

typedef _WardrobeItem = ({Clothing clothing, String colorName});

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context) {
    final currentUserId = userId;
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: CustomPaint(
                  size: Size.square(32),
                  painter: _NuanceMark(),
                ),
              ),
              SizedBox(width: 10),
              Text(
                'Nuance',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2.5,
                ),
              ),
            ],
          ),
        ),
        centerTitle: true,
      ),
      body: currentUserId == null
          ? const Center(child: Text('Gardırobunu görmek için giriş yap.'))
          : _WardrobeList(key: ValueKey(currentUserId), userId: currentUserId),
    );
  }
}

class _WardrobeList extends StatefulWidget {
  const _WardrobeList({required super.key, required this.userId});

  final int userId;

  @override
  State<_WardrobeList> createState() => _WardrobeListState();
}

class _WardrobeListState extends State<_WardrobeList> {
  late Future<List<_WardrobeItem>> _items = _loadItems();
  String? _category;
  String? _color;

  Future<List<_WardrobeItem>> _loadItems() async {
    final database = await DatabaseHelper.instance.database;
    final rows = await database.rawQuery(
      '''
      SELECT clothes.*, colors.name AS colorName
      FROM clothes
      INNER JOIN users ON users.id = clothes.userId
      LEFT JOIN colors ON colors.id = clothes.colorId
      WHERE clothes.userId = ?
      ORDER BY clothes.createdAt DESC, clothes.id DESC
      ''',
      [widget.userId],
    );
    final items = rows
        .map(
          (row) => (
            clothing: Clothing.fromMap(row),
            colorName: row['colorName'] as String? ?? 'Renk bilinmiyor',
          ),
        )
        .toList();
    // Son parçası silinen veya düzenlenen filtre artık seçilemez.
    if (!items.any((item) => item.clothing.category == _category)) {
      _category = null;
    }
    if (!items.any((item) => item.colorName == _color)) {
      _color = null;
    }
    return items;
  }

  Future<void> _showClothingDetails(_WardrobeItem item) {
    final clothing = item.clothing;
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(clothing.name),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Image.file(
                File(clothing.imagePath),
                height: 200,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Fotoğraf görüntülenemedi.'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Kategori: ${clothing.category}'),
            Text('Renk: ${item.colorName}'),
            Text('Mevsim: ${clothing.season}'),
            Text('Stil: ${clothing.style}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  Future<void> _openClothingForm([Clothing? clothing]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          ClothingDialog(userId: widget.userId, clothing: clothing),
    );
    if (!mounted || saved != true) return;
    setState(() {
      if (clothing == null) {
        _category = null;
        _color = null;
      }
      _items = _loadItems();
    });
  }

  Future<void> _deleteClothing(Clothing clothing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kıyafeti sil'),
        content: Text('“${clothing.name}” gardırobundan silinsin mi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    String message;
    try {
      final database = await DatabaseHelper.instance.database;
      // Kayıtlı bir kombin eksik kalmasın diye ona bağlı kıyafeti silmiyorum.
      final deleted = await database.delete(
        'clothes',
        where: '''
          id = ? AND userId = ?
          AND NOT EXISTS (
            SELECT 1 FROM outfit_items WHERE clothingId = clothes.id
          )
          ''',
        whereArgs: [clothing.id, widget.userId],
      );
      if (!mounted) return;
      if (deleted == 1) {
        setState(() {
          _items = _loadItems();
        });
        message = 'Kıyafet silindi.';
      } else {
        message = 'Kıyafet bulunamadı veya bir kombinde kullanılıyor.';
      }
    } catch (_) {
      message = 'Kıyafet silinemedi. Tekrar dene.';
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _filter(
    String label,
    String? selected,
    Set<String> values,
    ValueChanged<String?> onChanged,
  ) {
    final options = values.toList()..sort();
    return DropdownButton<String>(
      isExpanded: true,
      value: selected,
      hint: Text(label),
      items: [
        DropdownMenuItem<String>(child: Text(label)),
        for (final option in options)
          DropdownMenuItem(value: option, child: Text(option)),
      ],
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<_WardrobeItem>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Gardırop yüklenemedi.'),
                TextButton(
                  onPressed: () => setState(() => _items = _loadItems()),
                  child: const Text('Tekrar dene'),
                ),
              ],
            ),
          );
        }
        final items = snapshot.requireData;
        final categories = {for (final item in items) item.clothing.category};
        final colors = {for (final item in items) item.colorName};
        final visibleItems = items
            .where(
              (item) =>
                  (_category == null || item.clothing.category == _category) &&
                  (_color == null || item.colorName == _color),
            )
            .toList();
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gardırobuna hoş geldin',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const Text('Her tonda bir uyum.'),
                    const SizedBox(height: 12),
                    Text(
                      '${items.length} kıyafet · ${categories.length} kategori',
                    ),
                    DailyOutfitCard(
                      // Sekme değişince üst ekran yeniden kurulur. Filtre
                      // değişince ise widget aynı kalır ve öneri korunur.
                      key: ValueKey((_items, widget)),
                      userId: widget.userId,
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _openClothingForm,
                        icon: const Icon(Icons.add),
                        label: const Text('Kıyafet ekle'),
                      ),
                    ),
                    if (items.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final category = _filter(
                            'Tüm kategoriler',
                            _category,
                            categories,
                            (value) => setState(() => _category = value),
                          );
                          final color = _filter(
                            'Tüm renkler',
                            _color,
                            colors,
                            (value) => setState(() => _color = value),
                          );
                          final scale = MediaQuery.textScalerOf(context)
                              .scale(16);
                          if (constraints.maxWidth < 21 * scale) {
                            return Column(children: [category, color]);
                          }
                          return Row(
                            children: [
                              Expanded(child: category),
                              const SizedBox(width: 16),
                              Expanded(child: color),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (visibleItems.isEmpty)
              SliverToBoxAdapter(
                child: ListTile(
                  title: Text(
                    items.isEmpty
                        ? 'Gardırobunda henüz kıyafet yok.'
                        : 'Filtrelere uygun kıyafet bulunamadı.',
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: visibleItems.length,
                itemBuilder: (context, index) {
                  final item = visibleItems[index];
                  return ListTile(
                    onTap: () => _showClothingDetails(item),
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Kıyafet işlemleri',
                      onSelected: (action) {
                        if (action == 'edit') {
                          _openClothingForm(item.clothing);
                        } else {
                          _deleteClothing(item.clothing);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                        PopupMenuItem(value: 'delete', child: Text('Sil')),
                      ],
                    ),
                    leading: Image.file(
                      File(item.clothing.imagePath),
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(
                            width: 48,
                            child: Icon(Icons.checkroom),
                          ),
                    ),
                    title: Text(item.clothing.name),
                    subtitle: Text(
                      '${item.clothing.category} · ${item.colorName}',
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

// Askının ortasındaki N, Nuance yazısıyla birlikte kullanılır.
class _NuanceMark extends CustomPainter {
  const _NuanceMark();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final hanger = Path()
      ..moveTo(13, 5)
      ..cubicTo(13, 0, 21, 1, 19, 6)
      ..lineTo(16, 9)
      ..lineTo(16, 11)
      ..lineTo(30, 21)
      ..quadraticBezierTo(32, 24, 28, 24)
      ..lineTo(24, 24)
      ..moveTo(16, 11)
      ..lineTo(2, 21)
      ..quadraticBezierTo(0, 24, 4, 24)
      ..lineTo(8, 24)
      ..moveTo(12, 30)
      ..lineTo(12, 19)
      ..lineTo(20, 30)
      ..lineTo(20, 19);
    canvas.drawPath(hanger, stroke);
  }

  @override
  bool shouldRepaint(_NuanceMark oldDelegate) => false;
}
