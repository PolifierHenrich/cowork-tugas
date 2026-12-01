import 'package:cowork_tugas/features/chat/data/chat_models.dart';
import 'package:cowork_tugas/features/chat/presentation/stickers.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _msg(String id, {String type = 'text', String? sender = 'u1', String? content = 'Halo', String at = '2026-12-01T03:00:00Z', List<Map<String, dynamic>> reactions = const []}) => {
      'id': id,
      'conversation_id': 'c1',
      'sender_id': sender,
      'type': type,
      'content': content,
      'event': null,
      'task_id': null,
      'created_at': at,
      'deleted_at': null,
      'sender': sender == null ? null : {'id': sender, 'name': 'Andi'},
      'reply': null,
      'task': null,
      'message_reactions': reactions,
    };

void main() {
  test('reaksi dikelompokkan per emoji', () {
    final m = ChatMessage.fromMap(_msg('m1', reactions: [
      {'emoji': '👍', 'user_id': 'u1'},
      {'emoji': '👍', 'user_id': 'u2'},
      {'emoji': '🔥', 'user_id': 'u2'},
    ]));
    expect(m.reactions['👍'], {'u1', 'u2'});
    expect(m.reactions['🔥'], {'u2'});
  });

  test('pesan dari pengirim yang sama dalam 5 menit digabung (gaya Discord)', () {
    final a = ChatMessage.fromMap(_msg('a', at: '2026-12-01T03:00:00Z'));
    final b = ChatMessage.fromMap(_msg('b', at: '2026-12-01T03:03:00Z'));
    final c = ChatMessage.fromMap(_msg('c', at: '2026-12-01T03:10:00Z'));
    final other = ChatMessage.fromMap(_msg('d', sender: 'u2', at: '2026-12-01T03:11:00Z'));
    final sys = ChatMessage.fromMap(_msg('e', type: 'system', sender: null, at: '2026-12-01T03:11:30Z'));
    expect(isGroupedWithPrevious(a, null), isFalse);
    expect(isGroupedWithPrevious(b, a), isTrue);
    expect(isGroupedWithPrevious(c, b), isFalse); // lewat 5 menit
    expect(isGroupedWithPrevious(other, c), isFalse); // beda pengirim
    expect(isGroupedWithPrevious(sys, other), isFalse); // pesan sistem tidak digabung
  });

  test('kutipan balasan diisi dari pesan aslinya', () {
    final original = ChatMessage.fromMap(_msg('a', content: 'Bab 3 udah aku upload'));
    final reply = ChatMessage.fromMap({..._msg('b', content: 'Mantap!'), 'reply_to_id': 'a'});
    expect(reply.replyToId, 'a');
    expect(reply.reply, isNull);
    final filled = reply.withReplyTo(original);
    expect(filled.reply?.senderName, 'Andi');
    expect(filled.reply?.text, 'Bab 3 udah aku upload');
    expect(filled.content, 'Mantap!');
  });

  test('pesan stiker dikenali dan kodenya cocok dengan paket stiker', () {
    final m = ChatMessage.fromMap(_msg('s', type: 'sticker', content: 'gas'));
    expect(m.kind, MessageKind.sticker);
    expect(stickerByKey(m.content)?.label, 'Gas!');
    expect(stickerByKey('tidak-ada'), isNull);
    expect(m.asReplyPreview().text, 'Stiker');
    // Semua kode stiker unik.
    final keys = [for (final (_, list) in stickerPacks) ...list.map((s) => s.key)];
    expect(keys.toSet().length, keys.length);
  });

  test('mention dikenali dari nama lengkap atau nama depan', () {
    final m = ChatMessage.fromMap(_msg('m', content: 'Oke @rizki aku cek dulu'));
    expect(m.mentions('Rizki Siregar'), isTrue);
    expect(m.mentions('Dina'), isFalse);
  });

  test('pratinjau daftar chat', () {
    ConversationSummary s(Map<String, dynamic> extra) => ConversationSummary.fromMap({
          'id': 'c1',
          'type': 'group',
          'group_id': 'g1',
          'title': 'Kelompok 3',
          'color': 'sky',
          'other_user_id': null,
          'last_type': 'text',
          'last_content': 'Halo semua',
          'last_sender': 'Andi',
          'last_deleted': false,
          'last_at': '2026-12-01T03:00:00Z',
          'unread': 2,
          ...extra,
        });
    expect(s({}).preview, 'Andi: Halo semua');
    expect(s({}).unread, 2);
    expect(s({'last_type': 'task', 'last_content': 'Laporan ERD'}).preview, 'Tugas baru: Laporan ERD');
    expect(s({'last_deleted': true}).preview, 'Pesan dihapus');
    expect(s({'type': 'private', 'title': 'Dina'}).preview, 'Halo semua');
    expect(s({'last_type': null}).preview, 'Grup dibuat');
  });
}
