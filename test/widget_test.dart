import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nuance/main.dart';

void main() {
  testWidgets('uygulama ana menüden önce giriş akışını gösterir', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NuanceApp());

    expect(find.text('Nuance'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
