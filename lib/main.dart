import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'core/database/database_helper.dart';
import 'core/models/clothing.dart';
import 'core/models/color_compatibility.dart';
import 'features/outfit/outfit_builder_screen.dart';
import 'features/outfit/outfit_repository.dart';

const _demoUserId = 1;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = await DatabaseHelper.instance.database;
  await _ensureDemoUser(database);

  final clothes = await _loadClothes(database);
  final compatibilityRules = await _loadCompatibilityRules(database);

  runApp(
    MyApp(
      userId: _demoUserId,
      clothes: clothes,
      compatibilityRules: compatibilityRules,
      repository: DatabaseOutfitRepository(),
    ),
  );
}

Future<void> _ensureDemoUser(Database database) async {
  await database.insert('users', {
    'id': _demoUserId,
    'name': 'Demo Kullanıcı',
    'email': 'demo@nuance.local',
    'passwordHash': 'temporary-demo-user',
    'createdAt': DateTime.now().toUtc().toIso8601String(),
  }, conflictAlgorithm: ConflictAlgorithm.ignore);
}

Future<List<Clothing>> _loadClothes(Database database) async {
  final rows = await database.query(
    'clothes',
    where: 'userId = ?',
    whereArgs: [_demoUserId],
  );
  return rows.map(Clothing.fromMap).toList();
}

Future<List<ColorCompatibility>> _loadCompatibilityRules(
  Database database,
) async {
  final rows = await database.query('color_compatibility');
  return rows.map(ColorCompatibility.fromMap).toList();
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.userId,
    required this.clothes,
    required this.compatibilityRules,
    required this.repository,
  });

  final int userId;
  final List<Clothing> clothes;
  final List<ColorCompatibility> compatibilityRules;
  final OutfitRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nuance',
      home: OutfitBuilderScreen(
        userId: userId,
        clothes: clothes,
        compatibilityRules: compatibilityRules,
        repository: repository,
      ),
    );
  }
}
