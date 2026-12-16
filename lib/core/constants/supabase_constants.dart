class SupabaseConstants {
  static const String url = 'https://sinqzsswmecneliyjfrg.supabase.co';
  static const String anonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNpbnF6c3N3bWVjbmVsaXlqZnJnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA2MzY1NTAsImV4cCI6MjA5NjIxMjU1MH0.OzeHQIP86WjtC9zaTNVjrtzxxgBYQkNXLc8oz_1ZhTs';

  // Table Names
  static const String tableProfiles = 'profiles';
  static const String tableGameScores = 'game_scores';
  static const String tableDailyCheckins = 'daily_checkins';

  // OAuth Deep Link Redirect URL (Android-only, khớp AndroidManifest.xml & Supabase Dashboard)
  static const String oauthRedirectUrl = 'vn.childstudy.app://login-callback';

  // Storage Buckets
  static const String bucketGameAssets = 'game-assets';
  static String getGameAssetUrl(String fileName) =>
      '$url/storage/v1/object/public/$bucketGameAssets/$fileName';
}
