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
        ''',
        [outfit.id, userId],
      );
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
      final calendarRows = await transaction.query(
        'calendar_entries',
        where: 'outfitId = ?',
        whereArgs: [outfitId],
        limit: 1,
      );
      if (calendarRows.isNotEmpty) {
        throw StateError(
          'Takvim kaydı bulunan kombin düzenlenemez. '
          'Geçmiş giyim bilgileri korunur.',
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
