import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'seed_data.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'nuance.db');

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
        await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        passwordHash TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE colors (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        hex TEXT NOT NULL UNIQUE,
        red INTEGER NOT NULL,
        green INTEGER NOT NULL,
        blue INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE clothes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        name TEXT NOT NULL,
        imagePath TEXT NOT NULL,
        category TEXT NOT NULL,
        season TEXT NOT NULL,
        style TEXT NOT NULL,
        colorId INTEGER NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (colorId) REFERENCES colors(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE outfits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        name TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        isFavorite INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (userId) REFERENCES users(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE outfit_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        outfitId INTEGER NOT NULL,
        clothingId INTEGER NOT NULL,
        UNIQUE(outfitId, clothingId),
        FOREIGN KEY (outfitId) REFERENCES outfits(id)
          ON DELETE CASCADE,
        FOREIGN KEY (clothingId) REFERENCES clothes(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE calendar_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        outfitId INTEGER NOT NULL,
        date TEXT NOT NULL,
        isWorn INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (outfitId) REFERENCES outfits(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE color_compatibility (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        colorId INTEGER NOT NULL,
        compatibleColorId INTEGER NOT NULL,
        UNIQUE(colorId, compatibleColorId),
        FOREIGN KEY (colorId) REFERENCES colors(id)
          ON DELETE CASCADE,
        FOREIGN KEY (compatibleColorId) REFERENCES colors(id)
          ON DELETE CASCADE
      )
    ''');
    await SeedData.insertColors(db);
    await SeedData.insertColorCompatibility(db);
  }
}
