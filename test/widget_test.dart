import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:carebuddy_customer/main.dart';

void main() {
  testWidgets('CareBuddy boots to LoginScreen without role switcher UI',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const CareBuddyApp());
    expect(find.text('CareBuddy'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Welcome! Sign in'), findsOneWidget);
    expect(find.text('Companion / Helper'), findsNothing);
  });
}
