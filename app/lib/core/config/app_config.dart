abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const supabaseAuthRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
    defaultValue: 'http://localhost:3000/oauth/consent',
  );
  static const firebaseMessagingEnabled = bool.fromEnvironment(
    'FIREBASE_MESSAGING_ENABLED',
    defaultValue: false,
  );

  static bool supabaseInitialized = false;

  static bool get hasSupabaseConfig =>
      supabaseUrl.startsWith('https://') && supabasePublishableKey.isNotEmpty;

  static String authRedirectUrl({String? flow}) {
    final redirectUri = Uri.parse(supabaseAuthRedirectUrl);
    if (flow == null) return redirectUri.toString();
    return redirectUri
        .replace(queryParameters: {...redirectUri.queryParameters, 'flow': flow})
        .toString();
  }
}
