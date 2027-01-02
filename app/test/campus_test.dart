import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/campus/campus_repository.dart';
import 'package:uniflow/presentation/campus/delivery.dart';
import 'package:uniflow/presentation/career/career_screen.dart';

import 'campus_fake.dart';

void main() {
  test('booking times skip the past, clashes and closed days', () {
    const hours = Hours(days: [1], opens: 540, closes: 720);
    final monday = DateTime(2027, 1, 4);
    expect(
      hours.slots(monday, 60, [
        (DateTime(2027, 1, 4, 10), DateTime(2027, 1, 4, 11)),
      ], DateTime(2027, 1, 4, 8)),
      [DateTime(2027, 1, 4, 9), DateTime(2027, 1, 4, 11)],
    );
    expect(
      hours.slots(monday, 60, const [], DateTime(2027, 1, 4, 10, 30)),
      [DateTime(2027, 1, 4, 11)],
    );
    expect(hours.slots(DateTime(2027, 1, 5), 60, const [], monday), isEmpty);
  });

  void size(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('a student fills the form and applies for a job', (
    tester,
  ) async {
    size(tester);
    final repository = FakeCampus();
    await tester.pumpWidget(
      MaterialApp(
        home: CareerScreen(
          repository: repository,
          email: 'student@example.test',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shop assistant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply now'));
    await tester.pumpAndSettle();

    Future<void> fill(String label, String value) => tester.enterText(
      find.widgetWithText(TextFormField, label),
      value,
    );
    await fill('Full name', 'Demo Student');
    await fill('Phone number', '0800 000 0000');
    await fill('Department or programme', 'Demo department');
    await fill('Level (for example ND1)', 'ND1');
    await fill(
      'Why should they choose you?',
      'I am careful and I can start next week.',
    );
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.ensureVisible(find.text('Send application'));
    await tester.tap(find.text('Send application'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(repository.sent?.phone, '08000000000');
    expect(repository.sent?.email, 'student@example.test');
  });

  testWidgets('a deliverer sees the goods and places to accept', (
    tester,
  ) async {
    size(tester);
    await tester.pumpWidget(
      MaterialApp(home: DeliverScreen(repository: FakeCampus())),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 × Zobo'), findsOneWidget);
    expect(find.text('Demo Kitchen · Block A'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
  });
}
