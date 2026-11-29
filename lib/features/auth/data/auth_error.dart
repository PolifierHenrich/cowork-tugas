import 'package:supabase_flutter/supabase_flutter.dart';

/// Menerjemahkan error dari Supabase menjadi pesan yang mudah dipahami pengguna.
String authErrorMessage(Object error) {
  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'Email atau password salah.';
      case 'user_already_exists':
      case 'email_exists':
        return 'Email ini sudah terdaftar. Coba masuk.';
      case 'email_not_confirmed':
        return 'Email belum dikonfirmasi. Cek kotak masuk email kamu.';
      case 'weak_password':
        return 'Password terlalu lemah. Gunakan minimal 8 karakter.';
      case 'phone_exists':
        return 'Nomor HP ini sudah dipakai akun lain.';
      case 'otp_expired':
        return 'Kode salah atau sudah kedaluwarsa. Minta kode baru.';
      case 'sms_send_failed':
      case 'phone_provider_disabled':
        return 'Kode SMS belum bisa dikirim. Pengaturan SMS di Supabase belum aktif.';
      case 'over_email_send_rate_limit':
      case 'over_sms_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    }
    return error.message;
  }
  if (error is PostgrestException) {
    return error.message;
  }
  return 'Terjadi kesalahan. Periksa koneksi internet lalu coba lagi.';
}
