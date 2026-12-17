import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nuance/core/models/user.dart';
import 'package:nuance/features/auth/auth_flow.dart';
import 'package:nuance/features/auth/auth_repository.dart';

void main() {
  testWidgets('giriş ve kayıt ekranları arasında geçiş yapar', (
    WidgetTester tester,
  ) async {
    final repository = FakeAuthRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: AuthFlow(
          authRepository: repository,
          onAuthenticated: (_) async {},
        ),
      ),
    );

    expect(find.text('Nuance - Giriş'), findsOneWidget);
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    expect(find.text('Nuance - Kayıt'), findsOneWidget);

    await tester.tap(find.text('Zaten hesabın var mı? Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('Nuance - Giriş'), findsOneWidget);
  });

  testWidgets('geçerli giriş callback’i ile kullanıcıyı bildirir', (
    WidgetTester tester,
  ) async {
    final repository = FakeAuthRepository();
    User? authenticatedUser;

    await tester.pumpWidget(
      MaterialApp(
        home: AuthFlow(
          authRepository: repository,
          onAuthenticated: (user) async {
            authenticatedUser = user;
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'beyza@example.com');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();

    expect(authenticatedUser?.email, 'beyza@example.com');
  });

  testWidgets('kayıt tamamlanınca oluşturulan kullanıcıyı bildirir', (
    WidgetTester tester,
  ) async {
    final repository = FakeAuthRepository();
    User? authenticatedUser;

    await tester.pumpWidget(
      MaterialApp(
        home: AuthFlow(
          authRepository: repository,
          onAuthenticated: (user) async {
            authenticatedUser = user;
          },
        ),
      ),
    );

    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Beyza');
    await tester.enterText(find.byType(TextField).at(1), 'beyza@example.com');
    await tester.enterText(find.byType(TextField).at(2), '123456');
    await tester.enterText(find.byType(TextField).at(3), '123456');
    await tester.tap(find.text('Kayıt ol'));
    await tester.pumpAndSettle();

    expect(authenticatedUser?.name, 'Beyza');
    expect(authenticatedUser?.email, 'beyza@example.com');
  });
}

class FakeAuthRepository implements AuthRepository {
  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return User(
      id: 1,
      name: name,
      email: email,
      passwordHash: 'hash',
      createdAt: '2026-12-10',
    );
  }

  @override
  Future<User> login({required String email, required String password}) async {
    return User(
      id: 1,
      name: 'Beyza',
      email: email,
      passwordHash: 'hash',
      createdAt: '2026-12-10',
    );
  }
}
