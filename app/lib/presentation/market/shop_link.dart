import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Links that open one shop, such as `https://example.app/?shop=<id>`.
abstract final class ShopLink {
  static const _key = 'shared_shop';
  static final _id = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  /// Where the web app lives. Phones need telling; a browser already knows.
  static const _appUrl = String.fromEnvironment('APP_URL');

  /// The shop a link asked for, until it has been shown.
  static String? pending;

  static Uri of(String shopId) {
    final base = _appUrl.isNotEmpty
        ? _appUrl
        : kIsWeb
        ? Uri.base.origin
        : 'https://uniflow-app-amber.vercel.app';
    return Uri.parse(base).replace(path: '/', queryParameters: {'shop': shopId});
  }

  /// Remembered on the device, so it survives signing up or confirming an
  /// email before the shop can be shown.
  static Future<void> load(Uri opened) async {
    final prefs = await SharedPreferences.getInstance();
    final id = opened.queryParameters['shop']?.toLowerCase();
    if (id != null && _id.hasMatch(id)) {
      await prefs.setString(_key, id);
    }
    pending = prefs.getString(_key);
  }

  static Future<void> clear() async {
    pending = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
