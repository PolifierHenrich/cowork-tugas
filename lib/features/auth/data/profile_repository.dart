import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_providers.dart';
import 'auth_repository.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    this.phone,
    this.avatarUrl,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      email: map['email'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      avatarUrl: map['avatar_url'] as String?,
    );
  }

  final String id;
  final String email;
  final String name;
  final String? phone;
  final String? avatarUrl;
}

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Belum login');
    return user.id;
  }

  Future<UserProfile> fetchMyProfile() async {
    // Email & nomor HP hanya bisa dibaca pemiliknya lewat fungsi my_profile().
    final row = await _client.rpc('my_profile').single();
    return UserProfile.fromMap(row);
  }

  Future<void> updateName(String name) {
    return _client.from('users').update({'name': name}).eq('id', _uid);
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseClientProvider)),
);

/// Profil pengguna yang sedang login. Panggil `ref.invalidate(myProfileProvider)`
/// setelah mengubah profil supaya datanya dimuat ulang.
final myProfileProvider = FutureProvider<UserProfile>((ref) {
  // Dimuat ulang saat akun berganti, supaya tidak menampilkan profil akun sebelumnya.
  ref.watch(authStateProvider);
  return ref.watch(profileRepositoryProvider).fetchMyProfile();
});
