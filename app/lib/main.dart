import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'l10n/language.dart';
import 'presentation/auth/auth_callback_screen.dart';
import 'presentation/auth/auth_gate.dart';
import 'presentation/market/shop_link.dart';
import 'presentation/onboarding/onboarding_screen.dart';
import 'presentation/splash/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) usePathUrlStrategy();
  await ThemeController.load();
  await LanguageController.load();
  await OnboardingController.load();
  try {
    await ShopLink.load(Uri.base);
  } catch (error) {
    debugPrint('Could not read the shop link: $error');
  }

  if (AppConfig.hasSupabaseConfig) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabasePublishableKey,
      ).timeout(const Duration(seconds: 8));
      AppConfig.supabaseInitialized = true;
    } catch (error) {
      debugPrint(
        'Supabase is not ready; uni+flow will open in offline mode: $error',
      );
    }
  }

  runApp(const UniFlowApp(splash: true));
}

class UniFlowApp extends StatelessWidget {
  const UniFlowApp({super.key, this.splash = false});

  /// Whether to open with the animated logo.
  final bool splash;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'uni+flow',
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
                : splash
                ? const SplashScreen(child: _Launch())
                : const _Launch(),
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
              builder: (_) => const _Launch(),
            );
          }
          return null;
        },
      ),
    );
  }
}

/// The welcome pages on first launch, then the app.
class _Launch extends StatelessWidget {
  const _Launch();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: OnboardingController.seen,
    builder: (context, seen, _) =>
        seen ? const AuthGate() : const OnboardingScreen(),
  );
}
