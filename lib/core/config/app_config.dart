/// Runtime configuration read from `--dart-define` flags.
///
/// Runs completely out of the box using [MockLocalBackend] when
/// `USE_MOCK_BACKEND=true` (default) or when Supabase keys are omitted.
class AppConfig {
  const AppConfig._();

  static const bool useMockBackend = bool.fromEnvironment(
    'USE_MOCK_BACKEND',
    defaultValue: true,
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String publicWebBaseUrl = String.fromEnvironment(
    'PUBLIC_WEB_URL',
    defaultValue: 'https://cricpulse-852215792127.asia-southeast1.run.app',
  );

  static const String cricketApiKey = String.fromEnvironment(
    'CRICKET_API_KEY',
    defaultValue: '',
  );

  static bool get hasSupabaseCredentials =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isSupabaseActive => !useMockBackend && hasSupabaseCredentials;

  static String matchShareUrl(String matchId) =>
      '$publicWebBaseUrl/#/match/$matchId';

  static String overlayShareUrl(String matchId) =>
      '$publicWebBaseUrl/#/overlay/$matchId';

  static String tournamentShareUrl(String tournamentId) =>
      '$publicWebBaseUrl/#/tournament/$tournamentId';
}
