import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_providers.dart';

/// Semua operasi akun ke Supabase Auth dikumpulkan di sini,
/// supaya layar (UI) tidak berbicara langsung dengan Supabase.
class AuthRepository {
  AuthRepository(this._auth);

  final GoTrueClient _auth;

  User? get currentUser => _auth.currentUser;

  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

  /// Mengembalikan `true` jika pengguna langsung login,
  /// `false` jika harus konfirmasi email dulu.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _auth.signUp(
      email: email,
      password: password,
      data: {'name': name}, // dibaca trigger handle_new_auth_user
    );
    return response.session != null;
  }

  Future<void> signIn({required String email, required String password}) {
    return _auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() => _auth.signOut();

  /// Mengirim kode OTP ke nomor HP (format +62...).
  Future<void> sendPhoneOtp(String phone) {
    return _auth.updateUser(UserAttributes(phone: phone));
  }

  /// Memverifikasi kode OTP. Setelah berhasil, nomor tersimpan di akun.
  Future<void> verifyPhoneOtp({required String phone, required String code}) {
    return _auth.verifyOTP(
      type: OtpType.phoneChange,
      phone: phone,
      token: code,
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider).auth),
);

/// Berubah setiap kali pengguna login, logout, atau datanya diperbarui.
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);
