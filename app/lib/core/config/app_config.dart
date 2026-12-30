abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const firebaseMessagingEnabled = bool.fromEnvironment(
    'FIREBASE_MESSAGING_ENABLED',
    defaultValue: false,
  );

  static bool supabaseInitialized = false;

  static bool get hasSupabaseConfig =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;
}
