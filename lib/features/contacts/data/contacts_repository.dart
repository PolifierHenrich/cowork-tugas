import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_providers.dart';
import '../../../core/utils/phone.dart';

class MatchedContact {
  const MatchedContact({required this.userId, required this.name});

  final String userId;
  final String name;
}

/// Hash nomor HP yang dikirim ke server: SHA-256 dari digit nomor
/// internasional tanpa "+", contoh "6281234567890". Sama dengan di database.
String phoneHash(String e164) => sha256.convert(utf8.encode(e164.replaceAll(RegExp(r'\D'), ''))).toString();

class ContactsRepository {
  ContactsRepository(this._client);

  final SupabaseClient _client;

  /// Meminta izin membaca kontak. `true` jika diizinkan.
  Future<bool> requestPermission() async {
    final status = await FlutterContacts.permissions.request(PermissionType.read);
    return status == PermissionStatus.granted || status == PermissionStatus.limited;
  }

  /// Membaca kontak HP, meng-hash nomornya di perangkat, lalu meminta server
  /// mencocokkan hash tersebut dengan pengguna terdaftar.
  Future<List<MatchedContact>> syncAndMatch() async {
    final contacts = await FlutterContacts.getAll(properties: {ContactProperty.phone});
    final hashes = <String>{};
    for (final c in contacts) {
      for (final p in c.phones) {
        final e164 = normalizePhone(p.normalizedNumber ?? p.number);
        if (e164 != null) hashes.add(phoneHash(e164));
      }
    }
    if (hashes.isEmpty) return [];
    final rows = await _client.rpc('match_contacts', params: {'hashes': hashes.take(5000).toList()}) as List;
    return rows
        .map((r) => MatchedContact(userId: r['id'] as String, name: (r['name'] as String?) ?? 'Pengguna'))
        .toList();
  }
}

final contactsRepositoryProvider = Provider<ContactsRepository>((ref) => ContactsRepository(ref.watch(supabaseClientProvider)));
