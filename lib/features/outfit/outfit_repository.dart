import 'package:sqflite/sqflite.dart';

import '../../core/database/database_helper.dart';
import '../../core/models/clothing.dart';
import '../../core/models/outfit.dart';

class SavedOutfit {
  const SavedOutfit({required this.outfit, required this.clothes});

  final Outfit outfit;
  final List<Clothing> clothes;
}

abstract class OutfitRepository {
  Future<Map<int, String>> loadColorNames();

  Future<int> saveOutfit({
    required int userId,
    required String name,
    required List<Clothing> clothes,
  });

  Future<List<SavedOutfit>> loadOutfits({required int userId});

  Future<void> setFavorite({
    required int userId,
    required int outfitId,
    required bool isFavorite,
  });

  Future<void> updateOutfit({
    required int userId,
    required int outfitId,
    required String name,
    required List<Clothing> clothes,
  });

  Future<void> deleteOutfit({required int userId, required int outfitId});
}

class DatabaseOutfitRepository implements OutfitRepository {
  DatabaseOutfitRepository({Future<Database> Function()? databaseProvider})
    : _databaseProvider =
          databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  @override
  Future<Map<int, String>> loadColorNames() async {
    final database = await _databaseProvider();
    final rows = await database.query(
      'colors',
      columns: ['id', 'name'],
      orderBy: 'id',
    );
    return {for (final row in rows) row['id'] as int: row['name'] as String};
  }

  Future<void> _verifyOwnership(
    Transaction transaction,
    int userId,
    List<Clothing> clothes,
  ) async {
    final ids = clothes.map((item) => item.id!).toSet();
    if (ids.length != clothes.length) {
      throw ArgumentError('Aynı kıyafet iki kez seçilemez.');
    }
    final placeholders = List.filled(ids.length, '?').join(', ');
    final owned = await transaction.query(
      'clothes',
      columns: ['id'],
      where: 'userId = ? AND id IN ($placeholders)',
      whereArgs: [userId, ...ids],
    );
    if (owned.length != ids.length) {
      throw StateError('Seçilen kıyafetlerden biri gardırobunda bulunamadı.');
    }
  }

  @override
  Future<int> saveOutfit({
    required int userId,
    required String name,
    required List<Clothing> clothes,
  }) async {
    final outfitName = name.trim();
    if (outfitName.isEmpty) {
      throw ArgumentError('Kombin adı boş olamaz.');
    }
    if (clothes.isEmpty) {
      throw ArgumentError('Kombin en az bir kıyafet içermelidir.');
    }
    if (clothes.any((clothing) => clothing.userId != userId)) {
      throw ArgumentError('Başka kullanıcıya ait kıyafet seçilemez.');
    }
    if (clothes.any((clothing) => clothing.id == null)) {
      throw ArgumentError('Kimliği olmayan kıyafet kaydedilemez.');
    }

    final database = await _databaseProvider();
    return database.transaction((transaction) async {
      await _verifyOwnership(transaction, userId, clothes);
      final outfitId = await transaction.insert('outfits', {
        'userId': userId,
        'name': outfitName,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'isFavorite': 0,
      });

      for (final clothing in clothes) {
        await transaction.insert('outfit_items', {
          'outfitId': outfitId,
          'clothingId': clothing.id,
        });
      }

      return outfitId;
    });
  }

  @override
  Future<List<SavedOutfit>> loadOutfits({required int userId}) async {
    final database = await _databaseProvider();
    final outfitRows = await database.query(
      'outfits',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'createdAt DESC',
    );

    final savedOutfits = <SavedOutfit>[];
    for (final row in outfitRows) {
      final outfit = Outfit.fromMap(row);
      final clothingRows = await database.rawQuery(
        '''
        SELECT c.*
        FROM outfit_items oi
        INNER JOIN clothes c ON c.id = oi.clothingId
        WHERE oi.outfitId = ? AND c.userId = ?
          AND NOT EXISTS (
            SELECT 1 FROM outfit_items AS linked
            LEFT JOIN clothes AS piece ON piece.id = linked.clothingId
            WHERE linked.outfitId = oi.outfitId
              AND (piece.id IS NULL OR piece.userId <> c.userId)
          )
        ''',
        [outfit.id, userId],
      );
      if (clothingRows.isEmpty) continue;
      savedOutfits.add(
        SavedOutfit(
          outfit: outfit,
          clothes: clothingRows.map(Clothing.fromMap).toList(),
        ),
      );
    }

    return savedOutfits;
  }

  @override
  Future<void> setFavorite({
    required int userId,
    required int outfitId,
    required bool isFavorite,
  }) async {
    final database = await _databaseProvider();
    final updatedRows = await database.update(
      'outfits',
      {'isFavorite': isFavorite ? 1 : 0},
      where: 'id = ? AND userId = ?',
      whereArgs: [outfitId, userId],
    );
    if (updatedRows != 1) {
      throw StateError('Kombin bulunamadı veya kullanıcıya ait değil.');
    }
  }

  @override
  Future<void> updateOutfit({
    required int userId,
    required int outfitId,
    required String name,
    required List<Clothing> clothes,
  }) async {
    final outfitName = name.trim();
    if (outfitName.isEmpty) {
      throw ArgumentError('Kombin adı boş olamaz.');
    }
    if (clothes.isEmpty) {
      throw ArgumentError('Kombin en az bir kıyafet içermelidir.');
    }
    if (clothes.any((clothing) => clothing.userId != userId)) {
      throw ArgumentError('Başka kullanıcıya ait kıyafet seçilemez.');
    }
    if (clothes.any((clothing) => clothing.id == null)) {
      throw ArgumentError('Kimliği olmayan kıyafet kaydedilemez.');
    }

    final database = await _databaseProvider();
    await database.transaction((transaction) async {
      await _verifyOwnership(transaction, userId, clothes);
      // Aynı işlem içinde kontrol ederek geçmişin parça listesini koru.
      final worn = await transaction.query(
        'calendar_entries',
        columns: ['id'],
        where: 'outfitId = ? AND isWorn = 1 AND outfitId IN (SELECT id FROM outfits WHERE userId = ?)',
        whereArgs: [outfitId, userId],
        limit: 1,
      );
      if (worn.isNotEmpty) {
        throw StateError(
          'Giyilmiş bir kombin düzenlenemez. Değişiklikleri yeni bir kombin olarak kaydet.',
        );
      }
      final updatedRows = await transaction.update(
        'outfits',
        {'name': outfitName},
        where: 'id = ? AND userId = ?',
        whereArgs: [outfitId, userId],
      );
      if (updatedRows != 1) {
        throw StateError('Kombin bulunamadı veya kullanıcıya ait değil.');
      }

      await transaction.delete(
        'outfit_items',
        where: 'outfitId = ?',
        whereArgs: [outfitId],
      );
      for (final clothing in clothes) {
        await transaction.insert('outfit_items', {
          'outfitId': outfitId,
          'clothingId': clothing.id,
        });
      }
    });
  }

  @override
  Future<void> deleteOutfit({
    required int userId,
    required int outfitId,
  }) async {
    final database = await _databaseProvider();
    await database.transaction((transaction) async {
      final calendarRows = await transaction.query(
        'calendar_entries',
        where: 'outfitId = ?',
        whereArgs: [outfitId],
        limit: 1,
      );
      if (calendarRows.isNotEmpty) {
        throw StateError(
          'Takvim kaydı bulunan kombin silinemez. '
          'Geçmiş giyim bilgileri korunur.',
        );
      }

      final deletedRows = await transaction.delete(
        'outfits',
        where: 'id = ? AND userId = ?',
        whereArgs: [outfitId, userId],
      );
      if (deletedRows != 1) {
        throw StateError('Kombin bulunamadı veya kullanıcıya ait değil.');
      }
    });
  }
}
