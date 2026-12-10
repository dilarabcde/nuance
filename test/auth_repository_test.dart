import 'package:flutter_test/flutter_test.dart';
import 'package:nuance/features/auth/auth_repository.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  test('kayıt sonrası parola hash olarak saklanır ve giriş yapılır', () async {
    final database = FakeDatabase();
    final repository = DatabaseAuthRepository(
      databaseProvider: () async => database,
    );

    final registeredUser = await repository.register(
      name: 'Beyza',
      email: 'beyza@example.com',
      password: '123456',
    );
    final loggedInUser = await repository.login(
      email: 'BEYZA@example.com',
      password: '123456',
    );

    expect(registeredUser.id, 1);
    expect(database.rows.first['passwordHash'], isNot('123456'));
    expect(loggedInUser.id, 1);
    expect(loggedInUser.email, 'beyza@example.com');
  });

  test('aynı e-posta ile tekrar kayıt yapılamaz', () async {
    final database = FakeDatabase();
    final repository = DatabaseAuthRepository(
      databaseProvider: () async => database,
    );

    await repository.register(
      name: 'Beyza',
      email: 'beyza@example.com',
      password: '123456',
    );

    await expectLater(
      repository.register(
        name: 'Başka Kullanıcı',
        email: 'beyza@example.com',
        password: '654321',
      ),
      throwsStateError,
    );
  });

  test('yanlış parola ile giriş yapılamaz', () async {
    final database = FakeDatabase();
    final repository = DatabaseAuthRepository(
      databaseProvider: () async => database,
    );

    await repository.register(
      name: 'Beyza',
      email: 'beyza@example.com',
      password: '123456',
    );

    await expectLater(
      repository.login(email: 'beyza@example.com', password: 'yanlis'),
      throwsStateError,
    );
  });
}

class FakeDatabase implements Database {
  final rows = <Map<String, Object?>>[];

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
    if (whereArgs == null) {
      return rows;
    }
    final email = whereArgs.first as String;
    return rows.where((row) => row['email'] == email).toList();
  }

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    final id = rows.length + 1;
    rows.add({...values, 'id': id});
    return id;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
