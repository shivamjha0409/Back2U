import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:back2u/auth_screen.dart';

void main() {
  testWidgets('AuthScreen renders login and toggles to sign up', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));

    expect(find.text('Back2U'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Full name'), findsNothing);

    await tester.tap(find.text('New here? Create account'));
    await tester.pump();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Department'), findsOneWidget);
  });
}
