import 'package:material_ui/material_ui.dart';

import 'core/database/database_helper.dart';
import 'core/models/clothing.dart';
import 'core/models/color_compatibility.dart';
import 'core/models/user.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/assistant/color_scanner_screen.dart';
import 'features/auth/auth_flow.dart';
import 'features/auth/auth_repository.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/outfit/outfit_builder_screen.dart';
import 'features/outfit/outfit_repository.dart';
import 'features/wardrobe/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Giriş ekranı açılmadan veritabanı hazır olsun diye burada başlatıyorum.
  await DatabaseHelper.instance.database;
  runApp(const NuanceApp());
}

class NuanceApp extends StatelessWidget {
  const NuanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nuance',
      theme: AppTheme.light,
      initialRoute: AppRoutes.authentication,
      routes: {AppRoutes.authentication: (_) => const _AuthenticationGate()},
    );
  }
}

class _AuthenticationGate extends StatefulWidget {
  const _AuthenticationGate();

  @override
  State<_AuthenticationGate> createState() => _AuthenticationGateState();
}

class _AuthenticationGateState extends State<_AuthenticationGate> {
  int? _userId;

  Future<void> _onAuthenticated(User user) async {
    final userId = user.id;
    if (userId == null) {
      throw StateError('Oturum açan kullanıcının kimliği bulunamadı.');
    }
    // Bu kimlik, sonraki ekranlarda sadece o kullanıcıya ait kayıtları getirmek için kullanılıyor.
    if (!mounted) return;
    setState(() => _userId = userId);
  }

  @override
  Widget build(BuildContext context) {
    final userId = _userId;
    if (userId != null) {
      return _MainNavigationScreen(key: ValueKey(userId), userId: userId);
    }

    return AuthFlow(
      authRepository: DatabaseAuthRepository(),
      onAuthenticated: _onAuthenticated,
    );
  }
}

class _MainNavigationScreen extends StatefulWidget {
  const _MainNavigationScreen({super.key, required this.userId});

  final int userId;

  @override
  State<_MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<_MainNavigationScreen> {
  int _selectedIndex = 0;
  int _outfitRefreshVersion = 0;
  int _colorRefreshToken = 0;
  late Future<_OutfitTabData> _outfitData = _loadOutfitData();

  Future<_OutfitTabData> _loadOutfitData() async {
    final database = await DatabaseHelper.instance.database;
    // Kombin ekranına yalnızca oturum açan kişinin kıyafetlerini aktarıyorum.
    final clothingRows = await database.query(
      'clothes',
      where: 'userId = ?',
      whereArgs: [widget.userId],
      orderBy: 'createdAt DESC, id DESC',
    );
    final compatibilityRows = await database.query('color_compatibility');
    return _OutfitTabData(
      clothes: clothingRows
          .map(Clothing.fromMap)
          .where((clothing) => clothing.userId == widget.userId)
          .toList(growable: false),
      compatibilityRules: compatibilityRows
          .map(ColorCompatibility.fromMap)
          .toList(growable: false),
    );
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 1) {
        // Gardıropta eklenen yeni kıyafetler Kombin sekmesine gelince yüklensin.
        _outfitRefreshVersion++;
        _outfitData = _loadOutfitData();
      }
      // Renk ekranına dönünce öneriler güncel gardıroptan hesaplansın.
      if (index == 3) {
        _colorRefreshToken++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = widget.userId;
    // Bu sıralama alt menüdeki sekme indeksleriyle aynı olmalı.
    final pages = <Widget>[
      HomeScreen(key: const ValueKey(AppRoutes.wardrobe), userId: userId),
      _buildOutfitTab(userId),
      CalendarScreen(key: const ValueKey(AppRoutes.calendar), userId: userId),
      ColorScannerScreen(
        key: const ValueKey(AppRoutes.colorLab),
        userId: userId,
        refreshToken: _colorRefreshToken,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checkroom_outlined),
            selectedIcon: Icon(Icons.checkroom),
            label: 'Gardırop',
          ),
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            selectedIcon: Icon(Icons.style),
            label: 'Kombin',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Takvim',
          ),
          NavigationDestination(
            icon: Icon(Icons.color_lens_outlined),
            selectedIcon: Icon(Icons.color_lens),
            label: 'Renk',
          ),
        ],
      ),
    );
  }

  Widget _buildOutfitTab(int userId) {
    return FutureBuilder<_OutfitTabData>(
      key: ValueKey(_outfitRefreshVersion),
      future: _outfitData,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Kombin verileri yüklenemedi.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _outfitRefreshVersion++;
                    _outfitData = _loadOutfitData();
                  }),
                  child: const Text('Yeniden dene'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!;
        return OutfitBuilderScreen(
          key: ValueKey('outfit-$_outfitRefreshVersion'),
          userId: userId,
          clothes: data.clothes,
          compatibilityRules: data.compatibilityRules,
          repository: DatabaseOutfitRepository(),
        );
      },
    );
  }
}

class _OutfitTabData {
  const _OutfitTabData({
    required this.clothes,
    required this.compatibilityRules,
  });

  final List<Clothing> clothes;
  final List<ColorCompatibility> compatibilityRules;
}
