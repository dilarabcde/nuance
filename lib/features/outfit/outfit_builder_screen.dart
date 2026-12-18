import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models/clothing.dart';
import '../../core/models/color_compatibility.dart';
import 'missing_piece_assistant.dart';
import 'outfit_repository.dart';
import 'outfit_suggestion_engine.dart';

typedef ShoppingSearchLauncher = Future<bool> Function(Uri uri);

Future<bool> _launchShoppingSearch(Uri uri) {
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

class OutfitBuilderScreen extends StatefulWidget {
  const OutfitBuilderScreen({
    super.key,
    required this.userId,
    required this.clothes,
    required this.compatibilityRules,
    required this.repository,
    this.launchSearch,
  });

  final int userId;
  final List<Clothing> clothes;
  final List<ColorCompatibility> compatibilityRules;
  final OutfitRepository repository;
  final ShoppingSearchLauncher? launchSearch;

  @override
  State<OutfitBuilderScreen> createState() => _OutfitBuilderScreenState();
}

class _OutfitBuilderScreenState extends State<OutfitBuilderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _selectedClothes = <Clothing>[];
  final _savedOutfits = <SavedOutfit>[];

  bool _isSaving = false;
  bool _isLoadingOutfits = true;
  String? _selectionError;

  @override
  void initState() {
    super.initState();
    _loadSavedOutfits();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedOutfits() async {
    try {
      final savedOutfits = await widget.repository.loadOutfits(
        userId: widget.userId,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _savedOutfits
          ..clear()
          ..addAll(savedOutfits);
        _isLoadingOutfits = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingOutfits = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Kombinler yüklenemedi: $error')));
    }
  }

  void _toggleClothing(Clothing clothing) {
    setState(() {
      if (_selectedClothes.contains(clothing)) {
        _selectedClothes.remove(clothing);
      } else {
        _selectedClothes.add(clothing);
      }
      _selectionError = null;
    });
  }

  void _suggestOutfit() {
    final engine = OutfitSuggestionEngine(
      compatibilityRules: widget.compatibilityRules,
    );
    final suggestions = engine.suggest(
      userId: widget.userId,
      clothes: widget.clothes,
      limit: 1,
    );

    if (suggestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uyumlu kombin bulunamadı.')),
      );
      return;
    }

    setState(() {
      _selectedClothes
        ..clear()
        ..addAll(suggestions.first.clothes);
      _selectionError = null;
    });
  }

  Future<void> _suggestMissingPiece() async {
    if (_selectedClothes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önce kombindeki kıyafetleri seçin.')),
      );
      return;
    }

    final assistant = MissingPieceAssistant(
      compatibilityRules: widget.compatibilityRules,
    );
    final suggestions = assistant.suggest(
      userId: widget.userId,
      selectedClothes: _selectedClothes,
      wardrobeClothes: widget.clothes,
    );
    if (suggestions.isEmpty) {
      final selection = List<Clothing>.of(_selectedClothes);
      late final Map<int, String> names;
      try {
        names = await widget.repository.loadColorNames();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Renkler yüklenemedi. Tekrar dene.')),
          );
        }
        return;
      }
      if (!mounted ||
          selection.length != _selectedClothes.length ||
          !selection.every(_selectedClothes.contains)) {
        return;
      }
      final shoppingSuggestion = assistant.suggestShopping(
        userId: widget.userId,
        selectedClothes: selection,
        wardrobeClothes: widget.clothes,
        colorNames: names,
      );
      if (shoppingSuggestion != null) {
        await _showShoppingSuggestion(shoppingSuggestion);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ortak renk veya eksik kategori bulunamadı.'),
          ),
        );
      }
      return;
    }

    final selected = await showDialog<Clothing>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eksik Parça Asistanı'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: suggestions.length,
            itemBuilder: (context, index) {
              final suggestion = suggestions[index];
              return ListTile(
                title: Text(suggestion.clothing.name),
                subtitle: Text(
                  '${suggestion.clothing.category} · '
                  'Gardıropta ${suggestion.wardrobeContribution} '
                  'farklı kombinle uyumlu',
                ),
                onTap: () => Navigator.pop(context, suggestion.clothing),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
    if (selected != null) {
      setState(() {
        _selectedClothes.add(selected);
        _selectionError = null;
      });
    }
  }

  Future<void> _showShoppingSuggestion(
    ShoppingSuggestion shoppingSuggestion,
  ) async {
    final shouldLaunch = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gardıropta uygun parça bulunamadı'),
        content: Text(
          '${shoppingSuggestion.searchQuery}\n'
          'Gardırobundaki parçalarla ${shoppingSuggestion.wardrobeContribution} farklı kombin oluşturabilirsin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kapat'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Alışverişte ara'),
          ),
        ],
      ),
    );
    if (shouldLaunch != true) {
      return;
    }

    final uri = Uri.https('www.trendyol.com', '/sr', {
      'q': shoppingSuggestion.searchQuery,
    });
    final launcher = widget.launchSearch ?? _launchShoppingSearch;
    try {
      final launched = await launcher(uri);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alışveriş sayfası açılamadı.')),
        );
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Alışveriş sayfası açılamadı: $error')),
      );
    }
  }

  Future<void> _saveOutfit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedClothes.isEmpty) {
      setState(() {
        _selectionError = 'En az bir kıyafet seçin.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _selectionError = null;
    });

    try {
      await widget.repository.saveOutfit(
        userId: widget.userId,
        name: _nameController.text.trim(),
        clothes: List<Clothing>.from(_selectedClothes),
      );
      await _loadSavedOutfits();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Kombin kaydedildi.')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Kombin kaydedilemedi: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _toggleFavorite(SavedOutfit savedOutfit) async {
    final outfitId = savedOutfit.outfit.id;
    if (outfitId == null) {
      return;
    }

    try {
      await widget.repository.setFavorite(
        userId: widget.userId,
        outfitId: outfitId,
        isFavorite: !savedOutfit.outfit.isFavorite,
      );
      await _loadSavedOutfits();
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Favori güncellenemedi: $error')));
    }
  }

  Future<void> _editOutfit(SavedOutfit savedOutfit) async {
    final result = await showDialog<_OutfitEditResult>(
      context: context,
      builder: (context) => _EditOutfitDialog(
        savedOutfit: savedOutfit,
        availableClothes: widget.clothes,
      ),
    );
    if (result == null) {
      return;
    }

    final outfitId = savedOutfit.outfit.id;
    if (outfitId == null) {
      return;
    }

    try {
      await widget.repository.updateOutfit(
        userId: widget.userId,
        outfitId: outfitId,
        name: result.name,
        clothes: result.clothes,
      );
      await _loadSavedOutfits();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Kombin güncellendi.')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError ? error.message : 'Kombin güncellenemedi.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteOutfit(SavedOutfit savedOutfit) async {
    final outfitId = savedOutfit.outfit.id;
    if (outfitId == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kombini sil'),
        content: Text(
          '${savedOutfit.outfit.name} kombinini silmek istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    try {
      await widget.repository.deleteOutfit(
        userId: widget.userId,
        outfitId: outfitId,
      );
      await _loadSavedOutfits();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Kombin silindi.')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Kombin silinemedi: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kombin Stüdyosu'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Yeni Kombin'),
              Tab(text: 'Kayıtlı Kombinler'),
              Tab(text: 'Favoriler'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildBuilder(),
            _buildSavedOutfits(),
            _buildSavedOutfits(favoritesOnly: true),
          ],
        ),
      ),
    );
  }

  Widget _buildBuilder() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Kombin adı',
                hintText: 'Örn. İş toplantısı kombini',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Kombin adı gereklidir.';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'Kıyafetleri seç (${_selectedClothes.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (_selectionError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  _selectionError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: widget.clothes.isEmpty
                ? const Center(
                    child: Text('Gardıropta gösterilecek kıyafet yok.'),
                  )
                : ListView.builder(
                    itemCount: widget.clothes.length,
                    itemBuilder: (context, index) {
                      final clothing = widget.clothes[index];
                      return CheckboxListTile(
                        value: _selectedClothes.contains(clothing),
                        onChanged: (_) => _toggleClothing(clothing),
                        title: Text(clothing.name),
                        subtitle: Text(
                          '${clothing.category} · '
                          '${clothing.season} · ${clothing.style}',
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _suggestOutfit,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Otomatik öner'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _suggestMissingPiece,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Eksik parça öner'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _saveOutfit,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isSaving ? 'Kaydediliyor...' : 'Kombini kaydet'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedOutfits({bool favoritesOnly = false}) {
    if (_isLoadingOutfits) {
      return const Center(child: CircularProgressIndicator());
    }
    final savedOutfits = favoritesOnly
        ? _savedOutfits
              .where((savedOutfit) => savedOutfit.outfit.isFavorite)
              .toList()
        : _savedOutfits;
    if (savedOutfits.isEmpty) {
      return Center(
        child: Text(
          favoritesOnly ? 'Favori kombin yok.' : 'Kayıtlı kombin yok.',
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: savedOutfits.length,
      itemBuilder: (context, index) {
        final savedOutfit = savedOutfits[index];
        final clothingNames = savedOutfit.clothes
            .map((clothing) => clothing.name)
            .join(', ');
        return Card(
          child: ListTile(
            title: Text(savedOutfit.outfit.name),
            subtitle: Text(
              clothingNames.isEmpty ? 'Kıyafet bilgisi yok.' : clothingNames,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Kombini düzenle',
                  onPressed: () => _editOutfit(savedOutfit),
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  tooltip: 'Kombini sil',
                  onPressed: () => _deleteOutfit(savedOutfit),
                  icon: const Icon(Icons.delete_outline),
                ),
                IconButton(
                  tooltip: savedOutfit.outfit.isFavorite
                      ? 'Favoriden çıkar'
                      : 'Favoriye ekle',
                  onPressed: () => _toggleFavorite(savedOutfit),
                  icon: Icon(
                    savedOutfit.outfit.isFavorite
                        ? Icons.favorite
                        : Icons.favorite_border,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OutfitEditResult {
  const _OutfitEditResult({required this.name, required this.clothes});

  final String name;
  final List<Clothing> clothes;
}

class _EditOutfitDialog extends StatefulWidget {
  const _EditOutfitDialog({
    required this.savedOutfit,
    required this.availableClothes,
  });

  final SavedOutfit savedOutfit;
  final List<Clothing> availableClothes;

  @override
  State<_EditOutfitDialog> createState() => _EditOutfitDialogState();
}

class _EditOutfitDialogState extends State<_EditOutfitDialog> {
  final _nameController = TextEditingController();
  final _selectedClothes = <Clothing>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.savedOutfit.outfit.name;
    _selectedClothes.addAll(widget.savedOutfit.clothes);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toggleClothing(Clothing clothing) {
    setState(() {
      if (_selectedClothes.contains(clothing)) {
        _selectedClothes.remove(clothing);
      } else {
        _selectedClothes.add(clothing);
      }
      _error = null;
    });
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _error = 'Kombin adı gereklidir.';
      });
      return;
    }
    if (_selectedClothes.isEmpty) {
      setState(() {
        _error = 'En az bir kıyafet seçin.';
      });
      return;
    }
    Navigator.pop(
      context,
      _OutfitEditResult(
        name: name,
        clothes: List<Clothing>.from(_selectedClothes),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kombini düzenle'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Kombin adı'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.availableClothes.length,
                itemBuilder: (context, index) {
                  final clothing = widget.availableClothes[index];
                  return CheckboxListTile(
                    value: _selectedClothes.contains(clothing),
                    onChanged: (_) => _toggleClothing(clothing),
                    title: Text(clothing.name),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}
