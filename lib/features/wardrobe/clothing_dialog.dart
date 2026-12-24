import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../core/database/database_helper.dart';
import '../../core/models/clothing.dart';
import '../../core/models/color_model.dart';

class ClothingDialog extends StatefulWidget {
  const ClothingDialog({super.key, required this.userId, this.clothing});

  final int userId;
  final Clothing? clothing;

  @override
  State<ClothingDialog> createState() => _ClothingDialogState();
}

class _ClothingDialogState extends State<ClothingDialog> {
  static const _categories = [
    'Üst giyim',
    'Alt giyim',
    'Elbise',
    'Dış giyim',
    'Ayakkabı',
    'Çanta',
    'Aksesuar',
  ];
  static const _seasons = ['İlkbahar', 'Yaz', 'Sonbahar', 'Kış', 'Dört mevsim'];

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.clothing?.name);
  late final _style = TextEditingController(text: widget.clothing?.style);
  late final _colors = _loadColors();
  late String? _category = widget.clothing?.category;
  late String? _season = widget.clothing?.season;
  late int? _colorId = widget.clothing?.colorId;
  XFile? _photo;
  bool _busy = false;
  String? _error;

  Future<List<ColorModel>> _loadColors() async {
    final database = await DatabaseHelper.instance.database;
    final rows = await database.query('colors', orderBy: 'name');
    return rows.map(ColorModel.fromMap).toList();
  }

  @override
  void dispose() {
    _name.dispose();
    _style.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await ImagePicker().pickImage(source: source);
      if (mounted && photo != null) setState(() => _photo = photo);
    } catch (_) {
      if (mounted) setState(() => _error = 'Fotoğraf açılamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final photo = _photo;
    final existing = widget.clothing;
    if (photo == null && existing == null) {
      setState(() => _error = 'Bir kıyafet fotoğrafı seç.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });

    Directory? photoDirectory;
    try {
      final database = await DatabaseHelper.instance.database;
      // Fotoğrafı telefonda saklıyorum. SQLite’a sadece dosya yolu gidiyor.
      var imagePath = existing?.imagePath ?? '';
      if (photo != null) {
        final documents = await getApplicationDocumentsDirectory();
        final wardrobeDirectory = Directory(
          path.join(documents.path, 'wardrobe'),
        );
        await wardrobeDirectory.create(recursive: true);
        photoDirectory = await wardrobeDirectory.createTemp('clothing_');
        imagePath = path.join(
          photoDirectory.path,
          'photo${path.extension(photo.path)}',
        );
        await photo.saveTo(imagePath);
      }
      final clothing = Clothing(
        userId: widget.userId,
        name: _name.text.trim(),
        imagePath: imagePath,
        category: _category!,
        season: _season!,
        style: _style.text.trim(),
        colorId: _colorId!,
        createdAt:
            existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
      );

      await database.transaction((transaction) async {
        final owners = await transaction.query(
          'users',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [clothing.userId],
          limit: 1,
        );
        if (owners.isEmpty) throw StateError('Kullanıcı bulunamadı.');
        final values = clothing.toMap()..remove('id');
        if (existing == null) {
          await transaction.insert('clothes', values);
          return;
        }

        // Kıyafeti düzenlersem geçmişte giyilen kombin de değişir. Bunu engelliyorum.
        final wornEntries = await transaction.rawQuery(
          '''
          SELECT 1
          FROM clothes
          JOIN outfit_items ON outfit_items.clothingId = clothes.id
          JOIN calendar_entries ON calendar_entries.outfitId = outfit_items.outfitId
          WHERE clothes.id = ? AND clothes.userId = ?
            AND calendar_entries.isWorn = 1
          LIMIT 1
          ''',
          [existing.id, clothing.userId],
        );
        if (wornEntries.isNotEmpty) throw const _WornClothing();
        final updated = await transaction.update(
          'clothes',
          values,
          where: 'id = ? AND userId = ?',
          whereArgs: [existing.id, clothing.userId],
        );
        if (updated != 1) throw StateError('Kıyafet bulunamadı.');
      });
    } catch (error) {
      if (photoDirectory != null) {
        try {
          await photoDirectory.delete(recursive: true);
        } on FileSystemException {
          // Temizleme başarısız olsa da kayıt hatasını kullanıcıya göster.
        }
      }
      if (mounted) {
        setState(() {
          _error = error is _WornClothing
              ? 'Giyim geçmişindeki kıyafetler düzenlenemez.'
              : 'Kıyafet kaydedilemedi. Tekrar dene.';
          _busy = false;
        });
      }
      return;
    }
    if (mounted) {
      setState(() => _busy = false);
      Navigator.of(context).pop(true);
    }
  }

  Widget _dropdown<T>(
    String label,
    Map<T, String> options,
    ValueChanged<T?> onChanged, {
    T? initialValue,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: initialValue,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      items: [
        for (final option in options.entries)
          DropdownMenuItem(value: option.key, child: Text(option.value)),
      ],
      onChanged: _busy ? null : onChanged,
      validator: (value) => value == null ? 'Bir seçenek belirle.' : null,
    );
  }

  String? _requiredText(String? value) =>
      value == null || value.trim().isEmpty ? 'Bu alanı doldur.' : null;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: FutureBuilder<List<ColorModel>>(
        future: _colors,
        builder: (context, snapshot) {
          final colors = snapshot.data ?? [];
          final existing = widget.clothing;
          final imagePath = _photo?.path ?? existing?.imagePath;
          return AlertDialog(
            title: Text(existing == null ? 'Kıyafet ekle' : 'Kıyafeti düzenle'),
            scrollable: true,
            content: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (imagePath != null && imagePath.isNotEmpty)
                    Image.file(
                      File(imagePath),
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.checkroom),
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _pickPhoto(ImageSource.camera),
                        child: const Text('Kamera'),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _pickPhoto(ImageSource.gallery),
                        child: const Text('Galeri'),
                      ),
                    ],
                  ),
                  TextFormField(
                    controller: _name,
                    enabled: !_busy,
                    decoration: const InputDecoration(labelText: 'Kıyafet adı'),
                    validator: _requiredText,
                  ),
                  _dropdown(
                    'Kategori',
                    {
                      for (final value in _categories) value: value,
                      if (existing != null)
                        existing.category: existing.category,
                    },
                    (value) => _category = value,
                    initialValue: existing?.category,
                  ),
                  _dropdown(
                    'Mevsim',
                    {
                      for (final value in _seasons) value: value,
                      if (existing != null) existing.season: existing.season,
                    },
                    (value) => _season = value,
                    initialValue: existing?.season,
                  ),
                  TextFormField(
                    controller: _style,
                    enabled: !_busy,
                    decoration: const InputDecoration(labelText: 'Stil'),
                    validator: _requiredText,
                  ),
                  if (colors.isNotEmpty)
                    _dropdown(
                      'Renk',
                      {for (final color in colors) color.id!: color.name},
                      (value) => _colorId = value,
                      initialValue:
                          colors.any((color) => color.id == existing?.colorId)
                          ? existing?.colorId
                          : null,
                    ),
                  if (snapshot.connectionState != ConnectionState.done)
                    const Text('Renkler yükleniyor…')
                  else if (colors.isEmpty)
                    const Text('Referans renkler yüklenemedi.'),
                  if (_error != null) Text(_error!),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: _busy || colors.isEmpty ? null : _save,
                child: const Text('Kaydet'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WornClothing implements Exception {
  const _WornClothing();
}
