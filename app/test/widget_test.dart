import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/core/config/app_config.dart';
import 'package:uniflow/presentation/auth/auth_callback_screen.dart';
import 'package:uniflow/main.dart';
import 'package:uniflow/presentation/navigation/uniflow_shell.dart';

void main() {
  test('password recovery uses the consent callback route', () {
    final redirect = Uri.parse(AppConfig.authRedirectUrl(flow: 'recovery'));

    expect(redirect.path, '/oauth/consent');
    expect(redirect.queryParameters['flow'], 'recovery');
  });

  testWidgets('callback route shows unavailable state without Supabase', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AuthCallbackScreen(flow: 'recovery')),
    );

    expect(find.text('Account service unavailable'), findsOneWidget);
    expect(find.text('Continue to uni+flow'), findsOneWidget);
  });

  testWidgets('configuration is required before authentication actions', (
    tester,
  ) async {
    await tester.pumpWidget(const UniFlowApp());

    expect(find.text('Welcome back.'), findsOneWidget);
    expect(find.textContaining('Connect a Supabase project'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('registration asks for an account name and consent', (
    tester,
  ) async {
    await tester.pumpWidget(const UniFlowApp());
    final create = find.text('New to uni+flow? Create an account');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();

    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(
      find.textContaining('I agree to create this account'),
      findsOneWidget,
    );
  });

  testWidgets('desktop shell exposes persistent navigation', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: UniFlowShell(
          email: 'student@example.test',
          onSignOut: () async {},
          onEnableNotifications: () async => false,
        ),
      ),
    );

    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
    expect(find.text('UniBot'), findsWidgets);
  });
}
