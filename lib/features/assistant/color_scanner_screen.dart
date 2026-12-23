import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_helper.dart';
import '../../core/models/clothing.dart';
import '../../core/models/color_compatibility.dart';
import '../../core/models/color_model.dart';
import '../outfit/outfit_repository.dart';
import '../outfit/outfit_suggestion_engine.dart';
import 'color_analysis.dart';
import 'color_outfit_suggester.dart';

class ColorScannerScreen extends StatefulWidget {
  const ColorScannerScreen({
    super.key,
    required this.userId,
    this.refreshToken = 0,
  });

  final int userId;
  final int refreshToken;

  @override
  State<ColorScannerScreen> createState() => _ColorScannerScreenState();
}

class _ColorScannerScreenState extends State<ColorScannerScreen> {
  final _picker = ImagePicker();
  final _analysis = const ColorAnalysis();
  final _outfitSuggester = const ColorOutfitSuggester();
  final _scannedColors = <_ScannedColor>[];

  List<ColorModel> _colors = const [];
  List<ColorCompatibility> _compatibilityRules = const [];
  List<Clothing> _clothes = const [];
  List<_SavedOutfitColors> _savedOutfits = const [];
  String? _photoPath;
  double? _photoAspectRatio;
  double _sampleCenterX = 0.5;
  double _sampleCenterY = 0.5;
  _ScannedColor? _pendingColor;
  bool _isLoading = true;
  bool _isAnalyzing = false;
  bool _isSavingSuggestedOutfit = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadReferenceData();
  }

  @override
  void didUpdateWidget(covariant ColorScannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.refreshToken != widget.refreshToken) {
      _loadReferenceData();
    }
  }

  Future<void> _loadReferenceData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final database = await DatabaseHelper.instance.database;
      final colorRows = await database.query('colors', orderBy: 'id ASC');
      final compatibilityRows = await database.query('color_compatibility');
      // Kıyafetleri kullanıcı kimliğiyle süzüyorum; başka hesabın verisi gelmesin.
      final clothingRows = await database.rawQuery(
        '''
        SELECT clothes.*
        FROM clothes
        INNER JOIN users ON users.id = clothes.userId
        WHERE clothes.userId = ?
        ORDER BY clothes.createdAt DESC, clothes.id DESC
        ''',
        [widget.userId],
      );
      final outfitRows = await database.rawQuery(
        '''
        SELECT outfits.id AS outfitId,
               outfits.name AS outfitName,
               clothes.colorId AS colorId
        FROM outfits
        INNER JOIN outfit_items ON outfit_items.outfitId = outfits.id
        INNER JOIN clothes ON clothes.id = outfit_items.clothingId
        WHERE outfits.userId = ? AND clothes.userId = ?
          AND NOT EXISTS (
            SELECT 1 FROM outfit_items AS linked
            LEFT JOIN clothes AS piece ON piece.id = linked.clothingId
            WHERE linked.outfitId = outfits.id
              AND (piece.id IS NULL OR piece.userId <> outfits.userId)
          )
        ORDER BY outfits.createdAt DESC, outfits.id DESC
        ''',
        [widget.userId, widget.userId],
      );

      final outfitNames = <int, String>{};
      final outfitColorIds = <int, Set<int>>{};
      // Kombin tablosundaki satırları aynı kombin altında renk kümesi olarak topluyorum.
      for (final row in outfitRows) {
        final outfitId = row['outfitId'] as int;
        outfitNames[outfitId] = row['outfitName'] as String;
        outfitColorIds
            .putIfAbsent(outfitId, () => <int>{})
            .add(row['colorId'] as int);
      }

      if (!mounted) return;
      setState(() {
        _colors = colorRows.map(ColorModel.fromMap).toList(growable: false);
        _compatibilityRules = compatibilityRows
            .map(ColorCompatibility.fromMap)
            .toList(growable: false);
        _clothes = clothingRows
            .map(Clothing.fromMap)
            .where((clothing) => clothing.userId == widget.userId)
            .toList(growable: false);
        _savedOutfits = outfitNames.entries
            .map(
              (entry) => _SavedOutfitColors(
                name: entry.value,
                colorIds: outfitColorIds[entry.key] ?? const {},
              ),
            )
            .toList(growable: false);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Renk verileri yüklenemedi: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    try {
      final photo = await _picker.pickImage(source: source, imageQuality: 90);
      if (photo == null || !mounted) return;

      setState(() {
        _isAnalyzing = true;
        _photoPath = photo.path;
        _photoAspectRatio = null;
        _sampleCenterX = 0.5;
        _sampleCenterY = 0.5;
        _pendingColor = null;
      });

      await _analyzePhoto(photo.path);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showMessage('Fotoğraf açılamadı: $error');
    }
  }

  Future<void> _analyzePhoto(String path) async {
    if (!mounted) return;
    setState(() => _isAnalyzing = true);

    try {
      final bytes = await File(path).readAsBytes();
      final decodedImage = img.decodeImage(bytes);
      if (decodedImage == null) {
        throw const FormatException('Fotoğraf okunamadı.');
      }

      // Küçük örnek karesi, kumaş dar olduğunda arka planın ölçüme karışmasını azaltır.
      final sampleSize = math.max(
        1,
        math.min(decodedImage.width, decodedImage.height) ~/ 20,
      );
      final centerX = (_sampleCenterX * decodedImage.width).round();
      final centerY = (_sampleCenterY * decodedImage.height).round();
      final left = (centerX - sampleSize ~/ 2)
          .clamp(0, decodedImage.width - sampleSize)
          .toInt();
      final top = (centerY - sampleSize ~/ 2)
          .clamp(0, decodedImage.height - sampleSize)
          .toInt();
      final measured = _analysis.averageRegion(
        decodedImage,
        left: left,
        top: top,
        width: sampleSize,
        height: sampleSize,
      );
      final closest = _analysis.nearestColor(measured, _colors);

      if (!mounted) return;
      setState(() {
        _photoAspectRatio = decodedImage.width / decodedImage.height;
        _pendingColor = closest == null
            ? null
            : _ScannedColor(measured: measured, referenceColor: closest.color);
        _isAnalyzing = false;
      });
      if (closest == null) {
        _showMessage('Referans renkler bulunamadı. Veritabanını kontrol et.');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showMessage('Fotoğraf analiz edilemedi: $error');
    }
  }

  void _moveSampleTo(Offset localPosition, Size previewSize) {
    final path = _photoPath;
    if (path == null || _isAnalyzing) return;
    setState(() {
      _sampleCenterX = (localPosition.dx / previewSize.width).clamp(0.02, 0.98);
      _sampleCenterY = (localPosition.dy / previewSize.height).clamp(
        0.02,
        0.98,
      );
    });
    _analyzePhoto(path);
  }

  void _addPendingColor() {
    final pending = _pendingColor;
    if (pending == null || _scannedColors.length >= 3) return;
    // Yeni ölçüm, kullanıcı ekle düğmesine basınca çoklu tarama listesine girer.
    setState(() {
      _scannedColors.add(pending);
      _pendingColor = null;
    });
  }

  void _removeScannedColor(int index) {
    setState(() => _scannedColors.removeAt(index));
  }

  void _changeReferenceColor(int index, int? colorId) {
    if (colorId == null) return;
    final selected = _colors.where((color) => color.id == colorId);
    if (selected.isEmpty) return;
    // Fotoğraftan ölçülen RGB kalır; sadece eşleşen referans rengini düzeltiyorum.
    setState(() {
      _scannedColors[index] = _scannedColors[index].copyWith(
        referenceColor: selected.first,
      );
    });
  }

  List<ColorModel> get _compatibleColors => _analysis.commonCompatibleColors(
    scannedColors: _scannedColors.map((scan) => scan.referenceColor),
    allColors: _colors,
    rules: _compatibilityRules,
  );

  List<Clothing> get _recommendedClothes {
    final compatibleIds = _compatibleColors
        .map((color) => color.id)
        .whereType<int>()
        .toSet();
    return _clothes
        .where((clothing) => compatibleIds.contains(clothing.colorId))
        .toList(growable: false);
  }

  List<_SavedOutfitColors> get _recommendedOutfits {
    final compatibleIds = _compatibleColors
        .map((color) => color.id)
        .whereType<int>()
        .toSet();
    return _savedOutfits
        .where(
          (outfit) => _outfitSuggester.matchesSaved(
            outfitColors: outfit.colorIds,
            compatibleColors: compatibleIds,
            scanCount: _scannedColors.length,
          ),
        )
        .toList(growable: false);
  }

  List<OutfitSuggestion> get _generatedOutfits {
    return _outfitSuggester.suggest(
      userId: widget.userId,
      clothes: _clothes,
      scannedColorIds: _scannedColors
          .map((scan) => scan.referenceColor.id)
          .whereType<int>(),
      compatibleColorIds: _compatibleColors
          .map((color) => color.id)
          .whereType<int>(),
      compatibilityRules: _compatibilityRules,
      limit: 25,
    );
  }

  Future<void> _saveSuggestedOutfit(OutfitSuggestion suggestion) async {
    final nameController = TextEditingController(
      text: 'Renk önerisi ${DateTime.now().day}.${DateTime.now().month}',
    );
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kombini kaydet'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Kombin adı'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(nameController.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (name == null || !mounted) return;

    setState(() => _isSavingSuggestedOutfit = true);
    try {
      await DatabaseOutfitRepository().saveOutfit(
        userId: widget.userId,
        name: name,
        clothes: suggestion.clothes,
      );
      if (mounted) _showMessage('Kombin kaydedildi.');
    } catch (error) {
      if (mounted) _showMessage('Kombin kaydedilemedi: $error');
    } finally {
      if (mounted) setState(() => _isSavingSuggestedOutfit = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Renk Laboratuvarı')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _LoadError(message: _loadError!, onRetry: _loadReferenceData)
          : _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final compatibleColors = _compatibleColors;
    final recommendedClothes = _recommendedClothes;
    final recommendedOutfits = _recommendedOutfits;
    final generatedOutfits = _generatedOutfits;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Kıyafetin rengini fotoğrafın ortasındaki küçük bir alandan ölç. '
          'Işık ve gölge sonucu etkileyebilir; bu nedenle renk eşleşmesi '
          'yaklaşık bir öneridir.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _isAnalyzing
                  ? null
                  : () => _pickAndAnalyze(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Fotoğraf çek'),
            ),
            OutlinedButton.icon(
              onPressed: _isAnalyzing
                  ? null
                  : () => _pickAndAnalyze(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galeriden seç'),
            ),
          ],
        ),
        if (_photoPath != null) ...[
          const SizedBox(height: 16),
          Text(
            'Ölçüm karesini taşımak için fotoğraftaki noktaya dokun.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: AspectRatio(
                aspectRatio: _photoAspectRatio ?? 1,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final sampleSide =
                        math.min(constraints.maxWidth, constraints.maxHeight) /
                        20;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => _moveSampleTo(
                        details.localPosition,
                        Size(constraints.maxWidth, constraints.maxHeight),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(_photoPath!),
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Center(
                                  child: Text('Fotoğraf görüntülenemedi.'),
                                ),
                          ),
                          IgnorePointer(
                            child: Align(
                              alignment: Alignment(
                                _sampleCenterX * 2 - 1,
                                _sampleCenterY * 2 - 1,
                              ),
                              child: Container(
                                width: sampleSide,
                                height: sampleSide,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black54,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          if (_isAnalyzing)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
        if (_pendingColor case final pending?) ...[
          const SizedBox(height: 12),
          _MeasuredColorCard(
            title: 'Ölçülen renk',
            measured: pending.measured,
            referenceColor: pending.referenceColor,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _scannedColors.length < 3 ? _addPendingColor : null,
            icon: const Icon(Icons.add),
            label: Text(
              _scannedColors.isEmpty
                  ? 'Taramalara ekle'
                  : 'Diğer renklere ekle (${_scannedColors.length}/3)',
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Taranan renkler (${_scannedColors.length}/3)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (_scannedColors.isNotEmpty)
              TextButton(
                onPressed: () => setState(_scannedColors.clear),
                child: const Text('Temizle'),
              ),
          ],
        ),
        if (_scannedColors.isEmpty)
          const Text('Uyum önerisi için en az bir renk tara.'),
        for (var index = 0; index < _scannedColors.length; index++)
          _ScannedColorCard(
            index: index,
            scan: _scannedColors[index],
            colors: _colors,
            onColorChanged: (colorId) => _changeReferenceColor(index, colorId),
            onRemove: () => _removeScannedColor(index),
          ),
        if (_scannedColors.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Ortak uyumlu renkler',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (compatibleColors.isEmpty)
            const Text('Bu renkler için ortak uyum rengi bulunamadı.'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: compatibleColors
                .map((color) => _ColorChip(color: color))
                .toList(growable: false),
          ),
          const SizedBox(height: 20),
          Text(
            'Gardırobundaki uyumlu parçalar',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (recommendedClothes.isEmpty)
            const Text('Bu renklerle uyumlu kıyafetin bulunamadı.'),
          for (final clothing in recommendedClothes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.checkroom_outlined),
              title: Text(clothing.name),
              subtitle: Text('${clothing.category} · ${clothing.style}'),
            ),
          const SizedBox(height: 20),
          Text(
            'Uyumlu kayıtlı kombinler',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (recommendedOutfits.isEmpty)
            const Text('Bu renklerle uyumlu kayıtlı kombinin bulunamadı.'),
          for (final outfit in recommendedOutfits)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.style_outlined),
              title: Text(outfit.name),
              subtitle: Text(
                '${outfit.colorIds.where((id) => compatibleColors.any((color) => color.id == id)).length} uyumlu renk',
              ),
            ),
          const SizedBox(height: 20),
          Text(
            'Taranan renge göre yeni kombinler',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (generatedOutfits.isEmpty)
            const Text(
              'Bu renkle uyumlu yeni kombin oluşturmak için gardırobunda '
              'uygun üst-alt veya elbise parçaları olmalı.',
            ),
          for (var index = 0; index < generatedOutfits.length; index++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kombin önerisi ${index + 1}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      generatedOutfits[index].clothes
                          .map((clothing) => clothing.name)
                          .join(' · '),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _isSavingSuggestedOutfit
                          ? null
                          : () => _saveSuggestedOutfit(generatedOutfits[index]),
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: const Text('Kombini kaydet'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _ScannedColor {
  const _ScannedColor({required this.measured, required this.referenceColor});

  final RgbColor measured;
  final ColorModel referenceColor;

  _ScannedColor copyWith({ColorModel? referenceColor}) => _ScannedColor(
    measured: measured,
    referenceColor: referenceColor ?? this.referenceColor,
  );
}

class _SavedOutfitColors {
  const _SavedOutfitColors({required this.name, required this.colorIds});

  final String name;
  final Set<int> colorIds;
}

class _MeasuredColorCard extends StatelessWidget {
  const _MeasuredColorCard({
    required this.title,
    required this.measured,
    required this.referenceColor,
  });

  final String title;
  final RgbColor measured;
  final ColorModel referenceColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ColorSwatch(hex: measured.hex, size: 38),
                const SizedBox(height: 4),
                const Text('Fotoğraf', style: TextStyle(fontSize: 10)),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Icon(Icons.arrow_forward, size: 16),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ColorSwatch(hex: referenceColor.hex, size: 38),
                const SizedBox(height: 4),
                const Text('Eşleşen', style: TextStyle(fontSize: 10)),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    'RGB: ${measured.red}, ${measured.green}, ${measured.blue}',
                  ),
                  Text('HEX: ${measured.hex}'),
                  Text(
                    'En yakın renk: ${referenceColor.name} (${referenceColor.hex})',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannedColorCard extends StatelessWidget {
  const _ScannedColorCard({
    required this.index,
    required this.scan,
    required this.colors,
    required this.onColorChanged,
    required this.onRemove,
  });

  final int index;
  final _ScannedColor scan;
  final List<ColorModel> colors;
  final ValueChanged<int?> onColorChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ColorSwatch(hex: scan.measured.hex, size: 32),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(Icons.arrow_forward, size: 14),
                ),
                _ColorSwatch(hex: scan.referenceColor.hex, size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tarama ${index + 1}: ${scan.measured.hex}  '
                    'RGB ${scan.measured.red}, ${scan.measured.green}, ${scan.measured.blue}',
                  ),
                ),
                IconButton(
                  tooltip: 'Taramayı kaldır',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            DropdownButtonFormField<int>(
              key: ValueKey('scan-$index-${scan.referenceColor.id}'),
              initialValue: scan.referenceColor.id,
              decoration: const InputDecoration(
                labelText: 'Eşleşen rengi düzelt',
                isDense: true,
              ),
              items: colors
                  .where((color) => color.id != null)
                  .map(
                    (color) => DropdownMenuItem<int>(
                      value: color.id,
                      child: Text(color.name),
                    ),
                  )
                  .toList(growable: false),
              onChanged: onColorChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({required this.color});

  final ColorModel color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: _ColorSwatch(hex: color.hex, size: 24),
      label: Text(color.name),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.hex, this.size = 44});

  final String hex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color(0xFF000000 | value),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Yeniden dene'),
            ),
          ],
        ),
      ),
    );
  }
}
