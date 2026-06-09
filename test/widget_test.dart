import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:attend_ease/screens/staff/login_screen.dart';

void main() {
  testWidgets('staff login screen shows sign in form',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: StaffLoginScreen()),
    );

    expect(find.text('Staff Login'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('New staff? Create an account'), findsOneWidget);
  });
}
