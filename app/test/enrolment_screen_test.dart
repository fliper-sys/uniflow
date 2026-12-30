import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/enrolment/enrolment_repository.dart';
import 'package:uniflow/presentation/enrolment/enrolment_screen.dart';

class _FakeRepository implements EnrolmentRepository {
  _FakeRepository({this.programmes = const [], this.enrolment});

  final List<Programme> programmes;
  Enrolment? enrolment;
  String? submittedProgrammeId;

  @override
  Future<Enrolment?> currentEnrolment() async => enrolment;

  @override
  Future<List<Option>> institutions() async => const [
    Option('i1', 'Test College'),
  ];

  @override
  Future<Catalogue> catalogue(String institutionId) async =>
      Catalogue(departments: const [], programmes: programmes);

  @override
  Future<List<Option>> levels(String programmeId) async => const [];

  @override
  Future<void> submit({
    required String institutionId,
    required String programmeId,
    String? levelId,
  }) async {
    submittedProgrammeId = programmeId;
    enrolment = const Enrolment(
      programmeName: 'Test Programme',
      status: 'pending',
    );
  }
}

Future<void> _pump(WidgetTester tester, EnrolmentRepository repository) async {
  await tester.pumpWidget(
    MaterialApp(home: EnrolmentScreen(repository: repository)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('explains an empty catalogue', (tester) async {
    await _pump(tester, _FakeRepository());

    expect(find.textContaining('No programmes have been'), findsOneWidget);
  });

  testWidgets('submits the chosen programme', (tester) async {
    final repository = _FakeRepository(
      programmes: const [Programme('p1', 'Test Programme')],
    );
    await _pump(tester, repository);

    await tester.tap(find.text('Programme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test Programme').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit for review'));
    await tester.pumpAndSettle();

    expect(repository.submittedProgrammeId, 'p1');
    expect(find.text('Your request is waiting for review.'), findsOneWidget);
  });

  testWidgets('hides the form while a request is pending', (tester) async {
    await _pump(
      tester,
      _FakeRepository(
        enrolment: const Enrolment(
          programmeName: 'Test Programme',
          status: 'pending',
        ),
      ),
    );

    expect(find.text('Submit for review'), findsNothing);
  });
}
