import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_providers.dart';
import '../../auth/data/auth_repository.dart';
import 'group_models.dart';

const _groupColumns = 'id, name, description, invite_code, color, group_members(count)';

class GroupsRepository {
  GroupsRepository(this._client);

  final SupabaseClient _client;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Belum login');
    return user.id;
  }

  Future<List<Group>> myGroups() async {
    final rows = await _client
        .from('group_members')
        .select('role, joined_at, groups($_groupColumns)')
        .eq('user_id', _uid)
        .order('joined_at', ascending: false);
    return rows.map(Group.fromMembership).toList();
  }

  Future<Group> group(String groupId) async {
    final row = await _client
        .from('group_members')
        .select('role, groups($_groupColumns)')
        .eq('user_id', _uid)
        .eq('group_id', groupId)
        .single();
    return Group.fromMembership(row);
  }

  Future<List<GroupMember>> members(String groupId) async {
    final rows = await _client
        .from('group_members')
        .select('user_id, role, joined_at, users(id, name)')
        .eq('group_id', groupId)
        .order('joined_at');
    final list = rows.map(GroupMember.fromMap).toList();
    // Ketua selalu di atas.
    list.sort((a, b) => a.role == b.role ? 0 : (a.role == GroupRole.ketua ? -1 : 1));
    return list;
  }

  /// Membuat grup. Trigger di database otomatis membuat chat grup
  /// dan menjadikan pembuat sebagai ketua.
  Future<String> createGroup({required String name, String? description, required GroupColor color}) async {
    final row = await _client
        .from('groups')
        .insert({
          'name': name,
          'description': (description?.isEmpty ?? true) ? null : description,
          'color': color.name,
          'owner_id': _uid,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<String> joinByCode(String code) async {
    final id = await _client.rpc('join_group_by_code', params: {'code': code});
    return id as String;
  }

  Future<List<GroupInvite>> myInvites() async {
    final rows = await _client
        .from('group_invites')
        .select('id, group_id, groups(name, color), inviter:users!group_invites_inviter_id_fkey(name)')
        .eq('invitee_id', _uid)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return rows.map(GroupInvite.fromMap).toList();
  }

  Future<void> respondInvite(String inviteId, {required bool accept}) {
    return _client.rpc('respond_to_invite', params: {'invite_id': inviteId, 'accept': accept});
  }

  Future<void> inviteUser({required String groupId, required String userId}) {
    return _client.from('group_invites').insert({'group_id': groupId, 'inviter_id': _uid, 'invitee_id': userId});
  }

  /// Id pengguna yang masih punya undangan menunggu di grup ini.
  Future<Set<String>> pendingInviteeIds(String groupId) async {
    final rows = await _client.from('group_invites').select('invitee_id').eq('group_id', groupId).eq('status', 'pending');
    return rows.map((r) => r['invitee_id'] as String).toSet();
  }

  Future<void> leave(String groupId) {
    return _client.from('group_members').delete().eq('group_id', groupId).eq('user_id', _uid);
  }

  Future<void> deleteGroup(String groupId) => _client.from('groups').delete().eq('id', groupId);

  Future<void> removeMember(String groupId, String userId) {
    return _client.from('group_members').delete().eq('group_id', groupId).eq('user_id', userId);
  }

  /// Menyerahkan jabatan ketua ke anggota lain; diri sendiri menjadi anggota biasa.
  /// Dikerjakan di database dalam satu langkah, jadi tidak mungkin ada 2 ketua atau 0 ketua.
  Future<void> transferLeadership(String groupId, String newLeaderId) {
    return _client.rpc('transfer_leadership', params: {'gid': groupId, 'new_leader': newLeaderId});
  }

  /// Membuat kode undangan baru (kode lama langsung tidak berlaku).
  Future<void> regenerateCode(String groupId) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // tanpa O/0/I/1 supaya tidak tertukar
    final rnd = Random.secure();
    final code = List.generate(8, (_) => chars[rnd.nextInt(chars.length)]).join();
    return _client.from('groups').update({'invite_code': code}).eq('id', groupId);
  }
}

final groupsRepositoryProvider = Provider<GroupsRepository>((ref) => GroupsRepository(ref.watch(supabaseClientProvider)));

final myGroupsProvider = FutureProvider<List<Group>>((ref) {
  ref.watch(authStateProvider); // muat ulang saat akun berganti
  return ref.watch(groupsRepositoryProvider).myGroups();
});

final myInvitesProvider = FutureProvider<List<GroupInvite>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(groupsRepositoryProvider).myInvites();
});

// Data per grup bergantung pada SIAPA yang login (misalnya peran ketua/anggota),
// jadi wajib dimuat ulang saat akun berganti, dan dibuang saat layarnya ditutup.
final groupProvider = FutureProvider.autoDispose.family<Group, String>((ref, id) {
  ref.watch(authStateProvider);
  return ref.watch(groupsRepositoryProvider).group(id);
});

final groupMembersProvider = FutureProvider.autoDispose.family<List<GroupMember>, String>((ref, id) {
  ref.watch(authStateProvider);
  return ref.watch(groupsRepositoryProvider).members(id);
});

/// Panggil setelah ada perubahan pada grup supaya semua layar memuat data terbaru.
void refreshGroups(WidgetRef ref, [String? groupId]) {
  ref.invalidate(myGroupsProvider);
  ref.invalidate(myInvitesProvider);
  if (groupId != null) {
    ref.invalidate(groupProvider(groupId));
    ref.invalidate(groupMembersProvider(groupId));
  }
}
