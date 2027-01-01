import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/unibot/unibot_repository.dart';
import 'package:uniflow/presentation/unibot/unibot_screen.dart';
import 'package:uniflow/theme/app_theme.dart';

class _FakeRepository implements UniBotRepository {
  String? service;

  @override
  Future<String> ask(
    List<ChatMessage> history, {
    required String service,
    String? paperId,
  }) async {
    this.service = service;
    return 'Test answer';
  }
}

void main() {
  testWidgets('sends the chosen service and shows the answer', (tester) async {
    final repository = _FakeRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: UniBotScreen(repository: repository, history: []),
        ),
      ),
    );

    await tester.tap(find.text('Quiz me'));
    await tester.enterText(find.byType(TextField), 'Cells');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(repository.service, 'quiz');
    expect(find.text('Test answer'), findsOneWidget);
  });
}
