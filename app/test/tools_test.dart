import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:uniflow/presentation/tools/gpa_screen.dart';
import 'package:uniflow/presentation/tools/planner_screen.dart';

void main() {
  test('weights grade points by course units', () {
    expect(gradePointAverage([(3, 4), (1, 2)]), 3.5);
    expect(gradePointAverage([]), 0);
  });

  testWidgets('keeps a new task', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: PlannerScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Read chapter 2');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Read chapter 2'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PlannerScreen.storageKey), contains('chapter 2'));
  });
}
