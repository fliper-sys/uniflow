abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const firebaseMessagingEnabled = bool.fromEnvironment(
    'FIREBASE_MESSAGING_ENABLED',
    defaultValue: false,
  );

  static bool supabaseInitialized = false;

  static bool get hasSupabaseConfig =>
      supabaseUrl.startsWith('https://') && supabasePublishableKey.isNotEmpty;
}
