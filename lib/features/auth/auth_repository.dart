import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/database_helper.dart';
import '../../core/models/user.dart';

abstract class AuthRepository {
  Future<User> register({
    required String name,
    required String email,
    required String password,
  });

  Future<User> login({required String email, required String password});
}

class DatabaseAuthRepository implements AuthRepository {
  DatabaseAuthRepository({Future<Database> Function()? databaseProvider})
    : _databaseProvider =
          databaseProvider ?? (() => DatabaseHelper.instance.database);

  final Future<Database> Function() _databaseProvider;

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedName.isEmpty) {
      throw ArgumentError('Ad soyad boş olamaz.');
    }
    if (!_isValidEmail(normalizedEmail)) {
      throw ArgumentError('Geçerli bir e-posta adresi girin.');
    }
    if (password.length < 6) {
      throw ArgumentError('Parola en az 6 karakter olmalıdır.');
    }

    final database = await _databaseProvider();
    final existingUsers = await database.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (existingUsers.isNotEmpty) {
      throw StateError('Bu e-posta adresi zaten kayıtlı.');
    }

    final createdAt = DateTime.now().toUtc().toIso8601String();
    final userId = await database.insert('users', {
      'name': normalizedName,
      'email': normalizedEmail,
      'passwordHash': _hashPassword(normalizedEmail, password),
      'createdAt': createdAt,
    }, conflictAlgorithm: ConflictAlgorithm.abort);
    return User(
      id: userId,
      name: normalizedName,
      email: normalizedEmail,
      passwordHash: _hashPassword(normalizedEmail, password),
      createdAt: createdAt,
    );
  }

  @override
  Future<User> login({required String email, required String password}) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_isValidEmail(normalizedEmail)) {
      throw ArgumentError('Geçerli bir e-posta adresi girin.');
    }
    if (password.isEmpty) {
      throw ArgumentError('Parola boş olamaz.');
    }

    final database = await _databaseProvider();
    final rows = await database.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('E-posta veya parola hatalı.');
    }

    final user = User.fromMap(rows.first);
    final expectedHash = _hashPassword(normalizedEmail, password);
    if (user.passwordHash != expectedHash) {
      throw StateError('E-posta veya parola hatalı.');
    }
    return user;
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  String _hashPassword(String email, String password) {
    final bytes = utf8.encode('$email:$password');
    return sha256.convert(bytes).toString();
  }
}
