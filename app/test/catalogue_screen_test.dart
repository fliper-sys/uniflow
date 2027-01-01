import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/enrolment/catalogue_repository.dart';
import 'package:uniflow/presentation/enrolment/catalogue_screen.dart';
import 'package:uniflow/presentation/enrolment/enrolment_repository.dart';

class _FakeRepository implements CatalogueRepository {
  final departments = <Option>[];
  bool published = false;

  @override
  Future<List<Option>> adminInstitutions() async => const [];

  @override
  Future<AdminCatalogue> load(String institutionId) async => AdminCatalogue(
    categories: const [Option('c1', 'ND')],
    departments: List.of(departments),
    programmes: [
      AdminProgramme('p1', 'Test Programme', published: published),
    ],
  );

  @override
  Future<void> addDepartment(String institutionId, String name) async {
    departments.add(Option('d1', name));
  }

  @override
  Future<void> addProgramme({
    required String institutionId,
    required String name,
    required String categoryId,
    String? departmentId,
    int? durationYears,
  }) async {}

  @override
  Future<void> setPublished(String programmeId, bool value) async {
    published = value;
  }

  @override
  Future<List<Option>> levels(String programmeId) async => const [];

  @override
  Future<void> addLevel(String programmeId, String label) async {}

  @override
  Future<void> generateYearLevels(String programmeId) async {}
}

Future<void> _pump(WidgetTester tester, CatalogueRepository repository) async {
  await tester.pumpWidget(
    MaterialApp(
      home: CatalogueScreen(
        repository: repository,
        institution: const Option('i1', 'Test College'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('adds a department', (tester) async {
    await _pump(tester, _FakeRepository());

    await tester.tap(find.text('Add department'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Test Department');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Test Department'), findsOneWidget);
  });

  testWidgets('publishes a draft programme', (tester) async {
    final repository = _FakeRepository();
    await _pump(tester, repository);

    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();

    expect(repository.published, isTrue);
    expect(find.text('Published'), findsOneWidget);
  });
}
