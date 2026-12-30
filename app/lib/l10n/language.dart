import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hausa.dart';

/// English or Hausa, remembered on this device.
abstract final class LanguageController {
  static const _key = 'language';
  static final language = ValueNotifier('en');

  static Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      language.value = saved == 'ha' ? 'ha' : 'en';
    } catch (_) {
      // Stay in English if storage is unavailable.
    }
  }

  static Future<void> set(String value) async {
    language.value = value;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, value);
    } catch (_) {
      // The choice still applies until the app closes.
    }
  }
}

/// Rebuilds translated text when the language changes.
class LanguageScope extends InheritedNotifier<ValueNotifier<String>> {
  LanguageScope({super.key, required super.child})
    : super(notifier: LanguageController.language);
}

extension Translate on BuildContext {
  String tr(String english) {
    final scope = dependOnInheritedWidgetOfExactType<LanguageScope>();
    return scope?.notifier?.value == 'ha'
        ? hausa[english] ?? english
        : english;
  }
}
