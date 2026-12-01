import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_providers.dart';
import '../../auth/data/auth_repository.dart';
import '../../groups/data/group_models.dart';
import 'chat_models.dart';

// Relasi ke users disebut eksplisit (!messages_sender_id_fkey) karena tabel
// message_reactions juga menghubungkan messages ↔ users, sehingga tanpa petunjuk
// Supabase menganggap relasinya ambigu.
// Pesan yang dibalas (reply_to_id) dan kartu tugas (task_id) diambil terpisah:
// PostgREST tidak bisa meng-embed relasi tabel ke dirinya sendiri (messages → messages),
// dan dengan cara ini chat tidak bergantung pada cache skema untuk relasi messages → tasks.
const _messageSelect = 'id, conversation_id, sender_id, type, content, event, task_id, reply_to_id, created_at, deleted_at, '
    'sender:users!messages_sender_id_fkey(id, name), '
    'message_reactions(emoji, user_id)';

class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;

  String get uid => _client.auth.currentUser!.id;

  Future<List<ConversationSummary>> myConversations() async {
    final rows = await _client.rpc('my_conversations') as List;
    return rows.map((r) => ConversationSummary.fromMap(r as Map<String, dynamic>)).toList();
  }

  Future<String> groupConversationId(String groupId) async {
    final row = await _client.from('conversations').select('id').eq('group_id', groupId).single();
    return row['id'] as String;
  }

  /// Orang yang bisa diajak chat pribadi: anggota dari semua grup yang diikuti.
  Future<List<(String id, String name)>> chatPartners() async {
    final rows = await _client.from('group_members').select('user_id, users(id, name)').neq('user_id', uid);
    final seen = <String>{};
    final out = <(String, String)>[];
    for (final r in rows) {
      final id = r['user_id'] as String;
      if (seen.add(id)) out.add((id, ((r['users'] as Map?)?['name'] as String?) ?? 'Pengguna'));
    }
    out.sort((a, b) => a.$2.toLowerCase().compareTo(b.$2.toLowerCase()));
    return out;
  }

  /// Grup yang sama-sama diikuti dengan pengguna lain (RLS hanya menampilkan grup kita).
  Future<List<Group>> sharedGroups(String otherUserId) async {
    final rows = await _client
        .from('group_members')
        .select('groups(id, name, description, invite_code, color, group_members(count))')
        .eq('user_id', otherUserId);
    return rows.where((r) => r['groups'] != null).map((r) => Group.fromMap(r['groups'] as Map<String, dynamic>)).toList();
  }

  Future<String> openPrivateChat(String otherUserId) async {
    final id = await _client.rpc('get_or_create_private_conversation', params: {'other_user': otherUserId});
    return id as String;
  }

  /// 150 pesan terakhir, diurutkan dari yang paling lama ke paling baru.
  Future<List<ChatMessage>> messages(String conversationId) async {
    final rows = await _client
        .from('messages')
        .select(_messageSelect)
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: false)
        .limit(150);
    final list = rows.map(ChatMessage.fromMap).toList().reversed.toList();

    // Lengkapi kutipan balasan. Biasanya pesan yang dibalas sudah ada di daftar;
    // kalau lebih lama dari 150 pesan terakhir, ambil sekaligus dalam satu query.
    final byId = {for (final m in list) m.id: m};
    final missing = list.map((m) => m.replyToId).whereType<String>().where((id) => !byId.containsKey(id)).toSet();
    if (missing.isNotEmpty) {
      final extra = await _client.from('messages').select(_messageSelect).inFilter('id', missing.toList());
      for (final m in extra.map(ChatMessage.fromMap)) {
        byId[m.id] = m;
      }
    }
    // Data kartu tugas untuk pesan bertipe "task".
    final taskIds = list.where((m) => m.kind == MessageKind.task).map((m) => m.taskId).whereType<String>().toSet();
    final tasks = <String, TaskEmbed>{};
    if (taskIds.isNotEmpty) {
      final rows = await _client.from('tasks').select('id, title, status, deadline, task_parts(status)').inFilter('id', taskIds.toList());
      for (final r in rows) {
        final t = TaskEmbed.fromMap(r);
        tasks[t.id] = t;
      }
    }

    return [
      for (final m in list)
        m.copyWith(
          reply: m.replyToId == null ? null : byId[m.replyToId]?.asReplyPreview(),
          task: m.taskId == null ? null : tasks[m.taskId],
        ),
    ];
  }

  Future<void> send(String conversationId, String text, {String? replyToId}) {
    return _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': uid,
      'type': 'text',
      'content': text.trim(),
      'reply_to_id': replyToId,
    });
  }

  Future<void> sendSticker(String conversationId, String stickerKey) {
    return _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': uid,
      'type': 'sticker',
      'content': stickerKey,
    });
  }

  Future<void> deleteMessage(String messageId) => _client.rpc('delete_message', params: {'mid': messageId});

  Future<void> toggleReaction(ChatMessage msg, String emoji) async {
    final mine = msg.reactions[emoji]?.contains(uid) ?? false;
    if (mine) {
      await _client.from('message_reactions').delete().eq('message_id', msg.id).eq('user_id', uid).eq('emoji', emoji);
    } else {
      await _client.from('message_reactions').insert({'message_id': msg.id, 'user_id': uid, 'emoji': emoji});
    }
  }

  Future<void> markRead(String conversationId) {
    return _client
        .from('conversation_members')
        .update({'last_read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .eq('user_id', uid);
  }

  Future<List<ReadState>> readStates(String conversationId) async {
    final rows = await _client.from('conversation_members').select('user_id, last_read_at').eq('conversation_id', conversationId);
    return rows
        .map((r) => ReadState(
              userId: r['user_id'] as String,
              lastReadAt: r['last_read_at'] == null ? null : DateTime.parse(r['last_read_at'] as String).toLocal(),
            ))
        .toList();
  }

  /// Berlangganan pesan baru, reaksi, status baca, dan sinyal "sedang mengetik".
  RealtimeChannel watch(
    String conversationId, {
    required void Function() onMessages,
    required void Function() onReadState,
    required void Function(String userId, String name) onTyping,
  }) {
    final byConversation = PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'conversation_id', value: conversationId);
    return _client
        .channel('chat-$conversationId')
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'messages', filter: byConversation, callback: (_) => onMessages())
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'message_reactions', callback: (_) => onMessages())
        .onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'conversation_members', filter: byConversation, callback: (_) => onReadState())
        .onBroadcast(
          event: 'typing',
          callback: (payload) {
            final id = payload['user_id'] as String?;
            if (id != null && id != uid) onTyping(id, (payload['name'] as String?) ?? 'Seseorang');
          },
        )
        .subscribe();
  }

  Future<void> sendTyping(RealtimeChannel channel, String name) {
    return channel.sendBroadcastMessage(event: 'typing', payload: {'user_id': uid, 'name': name});
  }

  Future<void> unwatch(RealtimeChannel channel) => _client.removeChannel(channel);
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) => ChatRepository(ref.watch(supabaseClientProvider)));

final conversationsProvider = FutureProvider<List<ConversationSummary>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).myConversations();
});

final groupConversationIdProvider = FutureProvider.autoDispose.family<String, String>((ref, groupId) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).groupConversationId(groupId);
});

final messagesProvider = FutureProvider.autoDispose.family<List<ChatMessage>, String>((ref, conversationId) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).messages(conversationId);
});

final readStatesProvider = FutureProvider.autoDispose.family<List<ReadState>, String>((ref, conversationId) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).readStates(conversationId);
});

final sharedGroupsProvider = FutureProvider.autoDispose.family<List<Group>, String>((ref, otherUserId) {
  ref.watch(authStateProvider);
  return ref.watch(chatRepositoryProvider).sharedGroups(otherUserId);
});

final totalUnreadProvider = Provider<int>((ref) {
  final list = ref.watch(conversationsProvider).value ?? const [];
  return list.fold(0, (sum, c) => sum + c.unread);
});
