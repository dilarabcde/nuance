import 'package:flutter_test/flutter_test.dart';
import 'package:nuance/core/models/clothing.dart';
import 'package:nuance/features/outfit/outfit_repository.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  Clothing clothing({int? id, required int userId}) {
    return Clothing(
      id: id,
      userId: userId,
      name: 'Kıyafet $id',
      imagePath: '',
      category: 'Üst giyim',
      season: 'İlkbahar',
      style: 'Klasik',
      colorId: 1,
      createdAt: '2026-12-10',
    );
  }

  test('kombini ve kıyafet bağlantılarını tek işlemde kaydeder', () async {
    final database = FakeDatabase();
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    final outfitId = await repository.saveOutfit(
      userId: 10,
      name: 'İş toplantısı',
      clothes: [clothing(id: 1, userId: 10), clothing(id: 2, userId: 10)],
    );

    expect(outfitId, 1);
    expect(database.insertedRows[0]['table'], 'outfits');
    expect(database.insertedRows[0]['values']['userId'], 10);
    expect(database.insertedRows[0]['values']['name'], 'İş toplantısı');
    expect(database.insertedRows[1]['table'], 'outfit_items');
    expect(database.insertedRows[1]['values']['outfitId'], 1);
    expect(database.insertedRows[1]['values']['clothingId'], 1);
    expect(database.insertedRows[2]['values']['clothingId'], 2);
  });

  test('başka kullanıcıya ait kıyafet kaydedilmez', () async {
    final database = FakeDatabase();
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    await expectLater(
      repository.saveOutfit(
        userId: 10,
        name: 'Yanlış sahip',
        clothes: [clothing(id: 1, userId: 99)],
      ),
      throwsArgumentError,
    );
    expect(database.insertedRows, isEmpty);
  });

  test('kimliği olmayan kıyafet kaydedilmez', () async {
    final database = FakeDatabase();
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    await expectLater(
      repository.saveOutfit(
        userId: 10,
        name: 'Kimliksiz',
        clothes: [clothing(userId: 10)],
      ),
      throwsArgumentError,
    );
    expect(database.insertedRows, isEmpty);
  });

  test('kullanıcıya ait kombinleri ve kıyafetlerini yükler', () async {
    final database = FakeDatabase(
      outfitRows: [
        {
          'id': 1,
          'name': 'İş toplantısı',
          'createdAt': '2026-12-10',
          'isFavorite': 0,
        },
      ],
      clothingRows: [
        {
          'id': 1,
          'userId': 10,
          'name': 'Beyaz gömlek',
          'imagePath': '',
          'category': 'Üst giyim',
          'season': 'İlkbahar',
          'style': 'Klasik',
          'colorId': 1,
          'createdAt': '2026-12-10',
        },
      ],
    );
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    final savedOutfits = await repository.loadOutfits(userId: 10);

    expect(savedOutfits, hasLength(1));
    expect(savedOutfits.first.outfit.name, 'İş toplantısı');
    expect(savedOutfits.first.clothes.first.name, 'Beyaz gömlek');
    expect(database.queryWhere, 'userId = ?');
    expect(database.queryWhereArgs, [10]);
    expect(database.rawQueryArgs, [1, 10]);
  });

  test('kullanıcıya ait kombinin favori durumunu günceller', () async {
    final database = FakeDatabase(updateCount: 1);
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    await repository.setFavorite(userId: 10, outfitId: 1, isFavorite: true);

    expect(database.updatedTable, 'outfits');
    expect(database.updatedValues, {'isFavorite': 1});
    expect(database.updateWhere, 'id = ? AND userId = ?');
    expect(database.updateWhereArgs, [1, 10]);
  });

  test('kombin adını ve kıyafetlerini günceller', () async {
    final database = FakeDatabase(
      updateCount: 1,
      deleteCount: 1,
      calendarRows: [
        {'isWorn': 0},
      ],
    );
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    await repository.updateOutfit(
      userId: 10,
      outfitId: 1,
      name: 'Yeni isim',
      clothes: [clothing(id: 2, userId: 10)],
    );

    final transaction = database.lastTransaction!;
    expect(transaction.updatedValues, {'name': 'Yeni isim'});
    expect(transaction.updateWhereArgs, [1, 10]);
    expect(transaction.deletedTable, 'outfit_items');
    expect(transaction.insertedRows.first['table'], 'outfit_items');
    expect(transaction.insertedRows.first['values']['clothingId'], 2);
  });

  test('Giyilen kombinin adı ve parçaları korunur', () async {
    final db = FakeDatabase(
      updateCount: 1,
      calendarRows: [
        {'isWorn': 1},
      ],
    );
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => db,
    );
    await expectLater(
      repository.updateOutfit(
        userId: 10,
        outfitId: 1,
        name: 'Yeni',
        clothes: [clothing(id: 2, userId: 10)],
      ),
      throwsStateError,
    );
    expect(db.lastTransaction!.updatedValues, isNull);
    expect(db.lastTransaction!.deletedTable, isNull);
    expect(db.insertedRows, isEmpty);
  });

  test(
    'Nesnede sahibi doğru görünen ama dolapta olmayan parça yazılamaz',
    () async {
      final db = FakeDatabase(updateCount: 1);
      final repository = DatabaseOutfitRepository(
        databaseProvider: () async => db,
      );
      final items = [clothing(id: 1, userId: 10), clothing(id: 99, userId: 10)];
      await expectLater(
        repository.saveOutfit(userId: 10, name: 'Yeni', clothes: items),
        throwsStateError,
      );
      await expectLater(
        repository.updateOutfit(
          userId: 10,
          outfitId: 1,
          name: 'Yeni',
          clothes: items,
        ),
        throwsStateError,
      );
      expect(db.lastTransaction!.updatedValues, isNull);
      expect(db.lastTransaction!.deletedTable, isNull);
      expect(db.insertedRows, isEmpty);
    },
  );

  test('takvim kaydı olmayan kombini siler', () async {
    final database = FakeDatabase(deleteCount: 1);
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    await repository.deleteOutfit(userId: 10, outfitId: 1);

    final transaction = database.lastTransaction!;
    expect(transaction.deletedTable, 'outfits');
    expect(transaction.deleteWhereArgs, [1, 10]);
  });

  test('takvim kaydı bulunan kombini silmez', () async {
    final database = FakeDatabase(
      deleteCount: 1,
      calendarRows: [
        {'id': 1, 'outfitId': 1},
      ],
    );
    final repository = DatabaseOutfitRepository(
      databaseProvider: () async => database,
    );

    await expectLater(
      repository.deleteOutfit(userId: 10, outfitId: 1),
      throwsStateError,
    );
    expect(database.lastTransaction!.deletedTable, isNull);
  });
}

class FakeDatabase implements Database {
  FakeDatabase({
    this.outfitRows = const [],
    this.clothingRows = const [],
    this.updateCount = 0,
    this.deleteCount = 0,
    this.calendarRows = const [],
  });

  final List<Map<String, Object?>> outfitRows;
  final List<Map<String, Object?>> clothingRows;
  final insertedRows = <Map<String, dynamic>>[];
  String? queryWhere;
  List<Object?>? queryWhereArgs;
  List<Object?>? rawQueryArgs;
  String? updatedTable;
  Map<String, Object?>? updatedValues;
  String? updateWhere;
  List<Object?>? updateWhereArgs;
  final int updateCount;
  final int deleteCount;
  final List<Map<String, Object?>> calendarRows;
  FakeTransaction? lastTransaction;

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    queryWhere = where;
    queryWhereArgs = whereArgs;
    return outfitRows;
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    rawQueryArgs = arguments;
    return clothingRows;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    updatedTable = table;
    updatedValues = values;
    updateWhere = where;
    updateWhereArgs = whereArgs;
    return updateCount;
  }

  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) action, {
    bool? exclusive,
  }) {
    final transaction = FakeTransaction(
      insertedRows,
      updateCount: updateCount,
      deleteCount: deleteCount,
      calendarRows: calendarRows,
    );
    lastTransaction = transaction;
    return action(transaction);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeTransaction implements Transaction {
  FakeTransaction(
    this.insertedRows, {
    required this.updateCount,
    required this.deleteCount,
    required this.calendarRows,
  });

  final List<Map<String, dynamic>> insertedRows;
  final int updateCount;
  final int deleteCount;
  final List<Map<String, Object?>> calendarRows;
  Map<String, Object?>? updatedValues;
  List<Object?>? updateWhereArgs;
  String? deletedTable;
  List<Object?>? deleteWhereArgs;

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    insertedRows.add({'table': table, 'values': values});
    return insertedRows.length;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    updatedValues = values;
    updateWhereArgs = whereArgs;
    return updateCount;
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    deletedTable = table;
    deleteWhereArgs = whereArgs;
    return deleteCount;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    if (table == 'clothes') {
      expect(where, startsWith('userId = ? AND id IN ('));
      expect(whereArgs!.first, 10);
      return [
        for (final id in whereArgs.skip(1))
          if (id == 1 || id == 2) {'id': id},
      ];
    }
    if (where!.contains('isWorn = 1')) {
      expect(whereArgs, [1, 10]);
      return calendarRows.where((row) => row['isWorn'] == 1).toList();
    }
    return calendarRows;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
