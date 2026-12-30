import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark or follow the phone. Remembered on this device.
abstract final class ThemeController {
  static const _key = 'theme_mode';
  static final mode = ValueNotifier(ThemeMode.system);

  static Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      mode.value = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
    } catch (_) {
      // Keep following the phone if storage is unavailable.
    }
  }

  static Future<void> set(ThemeMode value) async {
    mode.value = value;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, value.name);
    } catch (_) {
      // The choice still applies until the app closes.
    }
  }
}
