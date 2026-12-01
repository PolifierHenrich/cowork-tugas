import '../../groups/data/group_models.dart';

DateTime? _date(dynamic v) => v == null ? null : DateTime.parse(v as String).toLocal();

enum MessageKind {
  text,
  sticker,
  system,
  task,
  other;

  static MessageKind parse(String? v) => switch (v) {
        'text' => MessageKind.text,
        'sticker' => MessageKind.sticker,
        'system' => MessageKind.system,
        'task' => MessageKind.task,
        _ => MessageKind.other,
      };
}

class ReplyPreview {
  const ReplyPreview({required this.id, required this.senderName, required this.text});

  final String id;
  final String senderName;
  final String text;
}

class TaskEmbed {
  const TaskEmbed({required this.id, required this.title, required this.isDone, this.deadline, this.doneParts = 0, this.totalParts = 0});

  factory TaskEmbed.fromMap(Map<String, dynamic> m) {
    final parts = (m['task_parts'] as List?) ?? const [];
    return TaskEmbed(
      id: m['id'] as String,
      title: m['title'] as String,
      isDone: m['status'] == 'selesai',
      deadline: _date(m['deadline']),
      doneParts: parts.where((p) => (p as Map)['status'] == 'selesai').length,
      totalParts: parts.length,
    );
  }

  final String id;
  final String title;
  final bool isDone;
  final DateTime? deadline;
  final int doneParts;
  final int totalParts;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.kind,
    required this.createdAt,
    this.senderId,
    this.senderName,
    this.content,
    this.event,
    this.taskId,
    this.task,
    this.replyToId,
    this.reply,
    this.deleted = false,
    this.reactions = const {},
  });

  /// Salinan pesan dengan kutipan balasan dan/atau data kartu tugas.
  ChatMessage copyWith({ReplyPreview? reply, TaskEmbed? task}) => ChatMessage(
        id: id,
        conversationId: conversationId,
        kind: kind,
        createdAt: createdAt,
        senderId: senderId,
        senderName: senderName,
        content: content,
        event: event,
        taskId: taskId,
        task: task ?? this.task,
        replyToId: replyToId,
        reply: reply ?? this.reply,
        deleted: deleted,
        reactions: reactions,
      );

  /// Kutipan pesan ini saat dibalas orang lain.
  ReplyPreview asReplyPreview() => ReplyPreview(
        id: id,
        senderName: senderName ?? 'Sistem',
        text: deleted ? 'Pesan dihapus' : (kind == MessageKind.sticker ? 'Stiker' : (content ?? '')),
      );

  ChatMessage withReplyTo(ChatMessage original) => copyWith(reply: original.asReplyPreview());

  factory ChatMessage.fromMap(Map<String, dynamic> m) {
    final sender = m['sender'] as Map<String, dynamic>?;
    final task = m['task'] as Map<String, dynamic>?;
    final reactions = <String, Set<String>>{};
    for (final r in (m['message_reactions'] as List?) ?? const []) {
      final map = r as Map<String, dynamic>;
      reactions.putIfAbsent(map['emoji'] as String, () => <String>{}).add(map['user_id'] as String);
    }
    return ChatMessage(
      id: m['id'] as String,
      conversationId: m['conversation_id'] as String,
      kind: MessageKind.parse(m['type'] as String?),
      createdAt: _date(m['created_at'])!,
      senderId: m['sender_id'] as String?,
      senderName: sender?['name'] as String?,
      content: m['content'] as String?,
      event: m['event'] as String?,
      taskId: m['task_id'] as String?,
      task: task == null ? null : TaskEmbed.fromMap(task),
      replyToId: m['reply_to_id'] as String?,
      deleted: m['deleted_at'] != null,
      reactions: reactions,
    );
  }

  final String id;
  final String conversationId;
  final MessageKind kind;
  final DateTime createdAt;
  final String? senderId;
  final String? senderName;
  final String? content;
  final String? event;
  final String? taskId;
  final TaskEmbed? task;
  final String? replyToId;
  final ReplyPreview? reply;
  final bool deleted;

  /// emoji → id pengguna yang bereaksi.
  final Map<String, Set<String>> reactions;

  bool get isSystem => kind == MessageKind.system;

  /// Apakah pesan menyebut nama seseorang dengan @Nama (tidak peka huruf besar/kecil).
  bool mentions(String name) {
    final text = content;
    if (text == null || name.trim().isEmpty) return false;
    final first = name.trim().split(RegExp(r'\s+')).first;
    final lower = text.toLowerCase();
    return lower.contains('@${name.toLowerCase()}') || lower.contains('@${first.toLowerCase()}');
  }
}

/// Satu baris di daftar "Pesan".
class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.isGroup,
    required this.title,
    required this.lastAt,
    this.groupId,
    this.groupColor = GroupColor.blue,
    this.otherUserId,
    this.preview = '',
    this.unread = 0,
  });

  factory ConversationSummary.fromMap(Map<String, dynamic> m) {
    final isGroup = m['type'] == 'group';
    final lastType = m['last_type'] as String?;
    final sender = m['last_sender'] as String?;
    String preview;
    if (lastType == null) {
      preview = isGroup ? 'Grup dibuat' : 'Mulai percakapan';
    } else if (m['last_deleted'] == true) {
      preview = 'Pesan dihapus';
    } else if (lastType == 'task') {
      preview = 'Tugas baru: ${m['last_content'] ?? ''}';
    } else if (lastType == 'system') {
      preview = (m['last_content'] as String?) ?? '';
    } else if (lastType == 'sticker') {
      preview = isGroup && sender != null ? '$sender: Stiker' : 'Stiker';
    } else {
      final text = (m['last_content'] as String?) ?? '';
      preview = isGroup && sender != null ? '$sender: $text' : text;
    }
    return ConversationSummary(
      id: m['id'] as String,
      isGroup: isGroup,
      title: (m['title'] as String?) ?? 'Percakapan',
      groupId: m['group_id'] as String?,
      groupColor: GroupColor.parse(m['color'] as String?),
      otherUserId: m['other_user_id'] as String?,
      preview: preview,
      lastAt: _date(m['last_at']) ?? DateTime.now(),
      unread: (m['unread'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final bool isGroup;
  final String title;
  final String? groupId;
  final GroupColor groupColor;
  final String? otherUserId;
  final String preview;
  final DateTime lastAt;
  final int unread;
}

/// Status baca setiap peserta (untuk centang biru).
class ReadState {
  const ReadState({required this.userId, this.lastReadAt});

  final String userId;
  final DateTime? lastReadAt;
}

/// Pesan ini "digabung" dengan pesan sebelumnya (gaya Discord):
/// pengirim sama, bukan pesan sistem, dan jaraknya < 5 menit.
bool isGroupedWithPrevious(ChatMessage msg, ChatMessage? prev) {
  if (prev == null) return false;
  if (msg.kind == MessageKind.system || prev.kind == MessageKind.system) return false;
  if (msg.kind == MessageKind.task || prev.kind == MessageKind.task) return false;
  if (msg.senderId == null || msg.senderId != prev.senderId) return false;
  return msg.createdAt.difference(prev.createdAt).inMinutes < 5;
}
