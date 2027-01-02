import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ink = Color(0xFF14291F);
  static const green = Color(0xFF0F4D35);
  static const lime = Color(0xFF7BC47F);
  static const canvas = Color(0xFFF5F3E8);
  static const softGreen = Color(0xFFE3EDD9);
  static const line = Color(0xFFE1E4D6);
  static const muted = Color(0xFF5F6F64);
  static const white = Color(0xFFFFFFFF);
  static const night = Color(0xFF101713);
  static const nightCard = Color(0xFF1D2821);
  static const moss = Color(0xFF34443A);
  static const nightField = Color(0xFF243129);
  static const nightMuted = Color(0xFFC3CFC7);
  static const peach = Color(0xFFFFA98A);
  static const yellow = Color(0xFFE6DA73);
  // Discover screen.
  static const zing = Color(0xFFC0F77F);
  static const coral = Color(0xFFF07458);
  static const sky = Color(0xFF86D4FF);
  static const mint = Color(0xFFD6F9A8);
  static const lavender = Color(0xFFC0B8F8);
  static const sage = Color(0xFFCEDAC4);
}

// A component text style replaces the inherited one, so it must name the font.
String? get _font => Typography.material2021(
  platform: defaultTargetPlatform,
).black.labelLarge?.fontFamily;

ChipThemeData _chips({
  required Color on,
  required Color onText,
  required Color off,
  required Color offText,
}) => ChipThemeData(
  color: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.selected) ? on : off,
  ),
  labelStyle: TextStyle(
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected) ? onText : offText,
    ),
  ),
  iconTheme: IconThemeData(color: offText, size: 18),
  checkmarkColor: onText,
  side: BorderSide.none,
  shape: const StadiumBorder(),
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
);

InputDecorationTheme _fields(Color fill, Color focus, [Color? edge]) {
  OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(22),
    borderSide: side,
  );
  return InputDecorationTheme(
    filled: true,
    fillColor: fill,
    border: border(BorderSide.none),
    // An edge keeps the floating label sitting on the box on dark screens.
    enabledBorder: border(
      edge == null ? BorderSide.none : BorderSide(color: edge),
    ),
    focusedBorder: border(BorderSide(color: focus, width: 1.5)),
  );
}

abstract final class AppTheme {
  /// The marketplace in whichever of light or dark the app is using.
  static ThemeData marketOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? market : light;

  /// Dark forest look for the marketplace.
  static ThemeData get market {
    final base = light;
    const text = AppColors.white;
    return base.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.green,
        brightness: Brightness.dark,
      ).copyWith(
        primary: AppColors.lime,
        onPrimary: AppColors.night,
        surface: AppColors.night,
        onSurface: text,
        onSurfaceVariant: AppColors.nightMuted,
        secondaryContainer: AppColors.moss,
      ),
      scaffoldBackgroundColor: AppColors.night,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.night,
        foregroundColor: text,
      ),
      iconTheme: const IconThemeData(color: text),
      textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
      // Drop-down menus are painted with this.
      canvasColor: AppColors.nightField,
      popupMenuTheme: const PopupMenuThemeData(color: AppColors.nightField),
      dialogTheme: const DialogThemeData(backgroundColor: AppColors.nightCard),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.nightCard,
      ),
      cardTheme: base.cardTheme.copyWith(
        color: AppColors.nightCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.moss),
        ),
      ),
      inputDecorationTheme: _fields(
        AppColors.nightField,
        AppColors.lime,
        AppColors.moss,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          foregroundColor: const WidgetStatePropertyAll(text),
          side: const WidgetStatePropertyAll(BorderSide(color: AppColors.moss)),
        ),
      ),
      chipTheme: _chips(
        on: AppColors.peach,
        onText: AppColors.night,
        off: AppColors.nightCard,
        offText: text,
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
        onSurfaceVariant: AppColors.nightMuted,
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
                ? Colors.white54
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      scaffoldBackgroundColor: AppColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      chipTheme: _chips(
        on: AppColors.green,
        onText: AppColors.white,
        off: AppColors.softGreen,
        offText: AppColors.ink,
      ),
      inputDecorationTheme: _fields(AppColors.white, AppColors.green),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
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
          textStyle: TextStyle(
            fontFamily: _font,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.line),
          shape: const StadiumBorder(),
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
