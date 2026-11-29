/// Konfigurasi yang dibaca saat build lewat `--dart-define-from-file=env.json`.
///
/// Salin `env.example.json` menjadi `env.json`, isi nilainya, lalu jalankan:
/// `flutter run --dart-define-from-file=env.json`
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
