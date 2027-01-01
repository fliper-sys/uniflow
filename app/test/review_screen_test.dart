import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/enrolment/review_repository.dart';
import 'package:uniflow/presentation/enrolment/review_screen.dart';

class _FakeRepository implements ReviewRepository {
  _FakeRepository({this.admin = true});

  final bool admin;
  bool? decision;

  @override
  Future<bool> isAdmin() async => admin;

  @override
  Future<List<PendingRequest>> pending() async => decision == null
      ? const [
          PendingRequest(
            id: 'e1',
            studentName: 'Test Student',
            programmeName: 'Test Programme',
          ),
        ]
      : const [];

  @override
  Future<void> review(String id, {required bool approve}) async {
    decision = approve;
  }
}

void main() {
  testWidgets('hides review from non-admins', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReviewEntry(repository: _FakeRepository(admin: false)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Review requests'), findsNothing);
  });

  testWidgets('approves after confirmation', (tester) async {
    final repository = _FakeRepository();
    await tester.pumpWidget(
      MaterialApp(home: ReviewScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(repository.decision, isNull);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(repository.decision, isTrue);
    expect(find.text('No requests are waiting.'), findsOneWidget);
  });
}
