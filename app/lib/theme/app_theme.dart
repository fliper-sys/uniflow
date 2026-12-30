import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ink = Color(0xFF14291F);
  static const green = Color(0xFF0F4D35);
  static const lime = Color(0xFFBFD97A);
  static const canvas = Color(0xFFF5F3E8);
  static const softGreen = Color(0xFFE3EDD9);
  static const line = Color(0xFFE1E4D6);
  static const muted = Color(0xFF5F6F64);
  static const white = Color(0xFFFFFFFF);
  static const night = Color(0xFF111A12);
  static const nightCard = Color(0xFF1C281D);
  static const moss = Color(0xFF3A4A2A);
  static const peach = Color(0xFFFFBE98);
}

abstract final class AppTheme {
  /// Dark forest look for the marketplace.
  static ThemeData get market {
    final base = light;
    const text = AppColors.white;
    return base.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.green,
        brightness: Brightness.dark,
      ).copyWith(primary: AppColors.lime, surface: AppColors.night),
      scaffoldBackgroundColor: AppColors.night,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.night,
        foregroundColor: text,
      ),
      iconTheme: const IconThemeData(color: text),
      textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
      cardTheme: base.cardTheme.copyWith(color: AppColors.nightCard),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.nightCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static ThemeData get dark {
    final base = market;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        onPrimary: AppColors.night,
        surface: AppColors.nightCard,
        onSurface: AppColors.white,
        onSurfaceVariant: const Color(0xFFB7C4B4),
        secondaryContainer: AppColors.moss,
        outline: AppColors.moss,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: base.filledButtonTheme.style?.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? AppColors.nightCard
                : AppColors.lime,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? Colors.white38
                : AppColors.night,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          foregroundColor: const WidgetStatePropertyAll(AppColors.white),
          side: const WidgetStatePropertyAll(BorderSide(color: AppColors.moss)),
        ),
      ),
    );
  }

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.green,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.green,
          onPrimary: AppColors.white,
          secondary: AppColors.lime,
          surface: AppColors.white,
          onSurface: AppColors.ink,
          outline: AppColors.line,
          secondaryContainer: AppColors.softGreen,
          onSurfaceVariant: AppColors.muted,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const _FadeSlideTransitions(),
        },
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      scaffoldBackgroundColor: AppColors.canvas,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 42,
          height: 1.08,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.8,
        ),
        headlineMedium: TextStyle(
          color: AppColors.ink,
          fontSize: 28,
          height: 1.15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
        ),
        titleLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: AppColors.ink,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          color: AppColors.muted,
          fontSize: 15,
          height: 1.55,
        ),
        bodyMedium: TextStyle(
          color: AppColors.muted,
          fontSize: 13,
          height: 1.5,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: AppColors.white,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class _FadeSlideTransitions extends PageTransitionsBuilder {
  const _FadeSlideTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
