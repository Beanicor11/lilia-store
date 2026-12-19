/// Public Supabase client configuration for Lilia Store.
/// Access is controlled by Supabase Row Level Security; never put a
/// service-role key in a Flutter or static web app.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://uknqzsnfmxecidsxmwzu.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_W1alpu_h7_ujjALhXkx6Jg_UH3TfWTb',
  );

  static bool get isConfigured =>
      !url.contains('YOUR_PROJECT_REF') &&
      !publishableKey.contains('YOUR_SUPABASE_PUBLISHABLE');
}
