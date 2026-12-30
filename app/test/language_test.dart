import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/l10n/language.dart';
import 'package:uniflow/presentation/airtime/airtime_screen.dart';

void main() {
  testWidgets('switches to Hausa while a screen is open', (tester) async {
    addTearDown(() => LanguageController.language.value = 'en');
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => LanguageScope(child: child!),
        home: const AirtimeScreen(),
      ),
    );
    expect(find.text('Phone number'), findsOneWidget);

    LanguageController.language.value = 'ha';
    await tester.pumpAndSettle();

    expect(find.text('Lambar waya'), findsOneWidget);
  });
}
