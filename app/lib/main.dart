import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'l10n/language.dart';
import 'presentation/auth/auth_callback_screen.dart';
import 'presentation/auth/auth_gate.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) usePathUrlStrategy();
  await ThemeController.load();
  await LanguageController.load();

  if (AppConfig.hasSupabaseConfig) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabasePublishableKey,
      ).timeout(const Duration(seconds: 8));
      AppConfig.supabaseInitialized = true;
    } catch (error) {
      debugPrint(
        'Supabase is not ready; UniFlow will open in offline mode: $error',
      );
    }
  }

  runApp(const UniFlowApp());
}

class UniFlowApp extends StatelessWidget {
  const UniFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'UniFlow',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        builder: (context, child) => LanguageScope(child: child!),
        initialRoute: kIsWeb ? Uri.base.path : '/',
        onGenerateInitialRoutes: (initialRoute) => [
          MaterialPageRoute<void>(
            settings: RouteSettings(name: initialRoute),
            builder: (_) => initialRoute == '/oauth/consent'
                ? AuthCallbackScreen(flow: Uri.base.queryParameters['flow'])
                : const AuthGate(),
          ),
        ],
        onGenerateRoute: (settings) {
          if (settings.name == '/oauth/consent') {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) =>
                  AuthCallbackScreen(flow: Uri.base.queryParameters['flow']),
            );
          }
          if (settings.name == '/') {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const AuthGate(),
            );
          }
          return null;
        },
      ),
    );
  }
}
