import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../auth/data/profile_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import 'stickers.dart';

const _quickReactions = ['👍', '❤️', '😂', '🔥', '👀', '✅'];

/// Isi percakapan + kolom ketik. Dipakai di tab Chat ruang grup dan di chat pribadi.
/// Gaya: gelembung & centang ala WhatsApp, pengelompokan pesan/reaksi/mention ala Discord.
class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key, required this.conversationId, required this.isGroup, this.placeholder = 'Tulis pesan'});

  final String conversationId;
  final bool isGroup;
  final String placeholder;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  RealtimeChannel? _channel;
  ChatMessage? _replyTo;
  bool _sending = false;
  DateTime _lastTypingSent = DateTime(2000);
  final Map<String, (String name, DateTime until)> _typing = {};
  Timer? _typingTimer;

  String get _cid => widget.conversationId;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(chatRepositoryProvider);
    _channel = repo.watch(
      _cid,
      onMessages: () {
        if (!mounted) return;
        ref.invalidate(messagesProvider(_cid));
      },
      onReadState: () {
        if (mounted) ref.invalidate(readStatesProvider(_cid));
      },
      onTyping: (id, name) {
        if (!mounted) return;
        setState(() => _typing[id] = (name, DateTime.now().add(const Duration(seconds: 4))));
        _typingTimer?.cancel();
        _typingTimer = Timer(const Duration(seconds: 4), () {
          if (!mounted) return;
          setState(() => _typing.removeWhere((_, v) => v.$2.isBefore(DateTime.now())));
        });
      },
    );
    _input.addListener(_onTyping);
  }

  @override
  void dispose() {
    final ch = _channel;
    if (ch != null) ref.read(chatRepositoryProvider).unwatch(ch);
    _typingTimer?.cancel();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onTyping() {
    setState(() {}); // ikon kirim aktif/nonaktif
    final ch = _channel;
    if (ch == null || _input.text.isEmpty) return;
    if (DateTime.now().difference(_lastTypingSent).inSeconds < 2) return;
    _lastTypingSent = DateTime.now();
    final name = ref.read(myProfileProvider).value?.name ?? 'Seseorang';
    ref.read(chatRepositoryProvider).sendTyping(ch, name);
  }

  Future<void> _markRead() async {
    try {
      await ref.read(chatRepositoryProvider).markRead(_cid);
      ref.invalidate(conversationsProvider);
    } catch (_) {
      // Tidak penting kalau gagal; dicoba lagi saat pesan berikutnya masuk.
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final reply = _replyTo;
    try {
      await ref.read(chatRepositoryProvider).send(_cid, text, replyToId: reply?.id);
      _input.clear();
      setState(() => _replyTo = null);
      ref.invalidate(messagesProvider(_cid));
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendSticker() async {
    final key = await pickSticker(context);
    if (key == null || !mounted) return;
    try {
      await ref.read(chatRepositoryProvider).sendSticker(_cid, key);
      ref.invalidate(messagesProvider(_cid));
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    }
  }

  Future<void> _openActions(ChatMessage m, String myId) async {
    final c = context.colors;
    final repo = ref.read(chatRepositoryProvider);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: c.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (s) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final e in _quickReactions)
                    Material(
                      color: (m.reactions[e]?.contains(myId) ?? false) ? c.primarySoft : c.bgSubtle,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(s).pop('react:$e'),
                        child: SizedBox.square(
                          dimension: 46,
                          child: Center(child: Text(e, style: const TextStyle(fontSize: 22))),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(Icons.reply_rounded, color: c.textPrimary),
              title: const Text('Balas'),
              onTap: () => Navigator.of(s).pop('reply'),
            ),
            if (m.kind == MessageKind.text)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Icon(Icons.copy_rounded, color: c.textPrimary),
                title: const Text('Salin teks'),
                onTap: () => Navigator.of(s).pop('copy'),
              ),
            if (m.senderId == myId)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Icon(Icons.delete_outline_rounded, color: c.revision),
                title: Text('Hapus pesan', style: TextStyle(color: c.revision)),
                onTap: () => Navigator.of(s).pop('delete'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    try {
      if (action.startsWith('react:')) {
        await repo.toggleReaction(m, action.substring(6));
        ref.invalidate(messagesProvider(_cid));
      } else if (action == 'reply') {
        setState(() => _replyTo = m);
        _focus.requestFocus();
      } else if (action == 'copy') {
        await Clipboard.setData(ClipboardData(text: m.content ?? ''));
        if (mounted) showMessage(context, 'Teks disalin');
      } else if (action == 'delete') {
        await repo.deleteMessage(m.id);
        ref.invalidate(messagesProvider(_cid));
      }
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final myId = ref.read(chatRepositoryProvider).uid;
    final myName = ref.watch(myProfileProvider).value?.name ?? '';
    final messages = ref.watch(messagesProvider(_cid));
    final reads = ref.watch(readStatesProvider(_cid)).value ?? const <ReadState>[];

    // Tandai sudah dibaca setiap kali daftar pesan berubah.
    ref.listen(messagesProvider(_cid), (_, next) {
      if (next.hasValue) _markRead();
    });

    final typingNames = _typing.values.where((v) => v.$2.isAfter(DateTime.now())).map((v) => v.$1).toList();

    return Column(
      children: [
        Expanded(
          child: switch (messages) {
            AsyncError(:final error) => Center(
              child: Text(authErrorMessage(error), style: AppText.body.copyWith(color: c.textSecondary)),
            ),
            AsyncData(:final value) when value.isEmpty => _EmptyChat(isGroup: widget.isGroup),
            AsyncData(:final value) => _MessageList(
              messages: value,
              myId: myId,
              myName: myName,
              isGroup: widget.isGroup,
              reads: reads,
              onLongPress: (m) => _openActions(m, myId),
              onReact: (m, e) async {
                try {
                  await ref.read(chatRepositoryProvider).toggleReaction(m, e);
                  ref.invalidate(messagesProvider(_cid));
                } catch (err) {
                  if (context.mounted) showMessage(context, authErrorMessage(err));
                }
              },
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
        if (typingNames.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
            child: Row(
              children: [
                const _TypingDots(),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    typingNames.length == 1 ? '${typingNames.first} sedang mengetik…' : '${typingNames.length} orang sedang mengetik…',
                    style: AppText.caption.copyWith(color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        _InputBar(
          controller: _input,
          focusNode: _focus,
          placeholder: widget.placeholder,
          sending: _sending,
          replyTo: _replyTo,
          onCancelReply: () => setState(() => _replyTo = null),
          onSend: _send,
          onSticker: _sendSticker,
          onAttach: () => showMessage(context, 'Kirim file & foto hadir di Fase 4b'),
        ),
      ],
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.isGroup});

  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const IconTile(icon: Icons.waving_hand_outlined, size: 72, radius: 24),
            const SizedBox(height: 12),
            Text('Belum ada pesan', style: AppText.h2.copyWith(color: c.textPrimary)),
            const SizedBox(height: 4),
            Text(
              isGroup ? 'Sapa teman-teman kelompokmu. Aktivitas tugas juga akan muncul di sini.' : 'Kirim pesan pertama.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.myId,
    required this.myName,
    required this.isGroup,
    required this.reads,
    required this.onLongPress,
    required this.onReact,
  });

  final List<ChatMessage> messages;
  final String myId;
  final String myName;
  final bool isGroup;
  final List<ReadState> reads;
  final ValueChanged<ChatMessage> onLongPress;
  final void Function(ChatMessage, String) onReact;

  bool _readByOthers(ChatMessage m) {
    final others = reads.where((r) => r.userId != myId).toList();
    if (others.isEmpty) return false;
    return others.every((r) => r.lastReadAt != null && !r.lastReadAt!.isBefore(m.createdAt));
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return formatDateLong(d);
  }

  @override
  Widget build(BuildContext context) {
    // Daftar dibalik supaya pesan terbaru selalu di bawah (dekat kolom ketik).
    final items = <Widget>[];
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final prev = i > 0 ? messages[i - 1] : null;
      final newDay = prev == null || _dayLabel(prev.createdAt) != _dayLabel(m.createdAt);
      if (newDay) items.add(_DateDivider(label: _dayLabel(m.createdAt)));
      final grouped = !newDay && isGroupedWithPrevious(m, prev);
      items.add(
        Padding(
          padding: EdgeInsets.only(top: grouped ? 3 : 12),
          child: switch (m.kind) {
            MessageKind.system => _SystemMessage(message: m),
            MessageKind.task => _TaskMessage(message: m),
            _ =>
              m.senderId == myId
                  ? _OutgoingMessage(message: m, myId: myId, read: _readByOthers(m), onLongPress: onLongPress, onReact: onReact)
                  : _IncomingMessage(
                      message: m,
                      myId: myId,
                      grouped: grouped,
                      isGroup: isGroup,
                      mentioned: m.mentions(myName),
                      onLongPress: onLongPress,
                      onReact: onReact,
                    ),
          },
        ),
      );
    }
    return ListView(reverse: true, padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), children: items.reversed.toList());
  }
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Row(
        children: [
          Expanded(child: Divider(color: c.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(label, style: AppText.small.copyWith(color: c.textMuted)),
          ),
          Expanded(child: Divider(color: c.border)),
        ],
      ),
    );
  }
}

class _SystemMessage extends StatelessWidget {
  const _SystemMessage({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (icon, fg, bg) = switch (message.event) {
      'part_done' => (Icons.check_circle_outline_rounded, c.done, c.doneBg),
      'task_done' => (Icons.celebration_outlined, c.done, c.doneBg),
      'revision' => (Icons.error_outline_rounded, c.revision, c.revisionBg),
      'task_reopened' => (Icons.replay_rounded, c.soon, c.soonBg),
      _ => (Icons.info_outline_rounded, c.primary, c.primarySoft),
    };
    return Center(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: message.taskId == null ? null : () => context.push('/task/${message.taskId}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    message.content ?? '',
                    style: AppText.small.copyWith(color: fg),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu tugas di chat (embed ala Discord).
class _TaskMessage extends StatelessWidget {
  const _TaskMessage({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = message.task;
    // Tugas sudah dihapus → cukup satu baris kecil supaya chat tidak penuh kartu kosong.
    if (t == null) {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: c.bgSubtle, borderRadius: BorderRadius.circular(AppRadius.lg)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline_rounded, size: 15, color: c.textMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Tugas "${message.content ?? ''}" sudah dihapus',
                  style: AppText.small.copyWith(color: c.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final color = t.isDone ? c.done : c.primary;
    return Container(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(t.isDone ? Icons.task_alt_rounded : Icons.add_task_rounded, size: 16, color: color),
              const SizedBox(width: 6),
              Text(t.isDone ? 'TUGAS SELESAI' : 'TUGAS BARU', style: AppText.small.copyWith(color: color)),
              const Spacer(),
              Text(formatTime(message.createdAt), style: AppText.small.copyWith(color: c.textMuted)),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.title, style: AppText.title.copyWith(color: c.textPrimary)),
          const SizedBox(height: 2),
          Text(
            [
              'Dibuat ${message.senderName ?? 'anggota'}',
              if (t.deadline != null) 'deadline ${formatDate(t.deadline!)}',
              if (t.totalParts > 0) '${t.doneParts}/${t.totalParts} bagian',
            ].join(' · '),
            style: AppText.caption.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 36),
              backgroundColor: c.primarySoft,
              foregroundColor: c.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: AppText.caption,
            ),
            onPressed: () => context.push('/task/${t.id}'),
            child: const Text('Buka tugas'),
          ),
        ],
      ),
    );
  }
}

/// Teks pesan dengan @mention diberi warna.
class _MessageText extends StatelessWidget {
  const _MessageText({required this.text, required this.color, required this.mentionColor});

  final String text;
  final Color color;
  final Color mentionColor;

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    final re = RegExp(r'@\w+');
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(
        TextSpan(
          text: m.group(0),
          style: TextStyle(color: mentionColor, fontWeight: FontWeight.w700),
        ),
      );
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return Text.rich(
      TextSpan(
        style: AppText.body.copyWith(color: color),
        children: spans,
      ),
    );
  }
}

class _ReplyQuote extends StatelessWidget {
  const _ReplyQuote({required this.reply, required this.onDark});

  final ReplyPreview reply;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = onDark ? c.onPrimary : c.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.16) : c.bgSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: fg, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(reply.senderName, style: AppText.small.copyWith(color: fg)),
          Text(
            reply.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(color: onDark ? c.onPrimary : c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Reactions extends StatelessWidget {
  const _Reactions({required this.message, required this.myId, required this.onReact});

  final ChatMessage message;
  final String myId;
  final void Function(ChatMessage, String) onReact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (message.reactions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final e in message.reactions.entries)
            Material(
              color: e.value.contains(myId) ? c.primarySoft : c.bgCard,
              shape: StadiumBorder(side: BorderSide(color: e.value.contains(myId) ? c.primary : c.border)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onReact(message, e.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  child: Text(
                    '${e.key} ${e.value.length}',
                    style: AppText.caption.copyWith(color: e.value.contains(myId) ? c.primary : c.textSecondary),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IncomingMessage extends StatelessWidget {
  const _IncomingMessage({
    required this.message,
    required this.myId,
    required this.grouped,
    required this.isGroup,
    required this.mentioned,
    required this.onLongPress,
    required this.onReact,
  });

  final ChatMessage message;
  final String myId;
  final bool grouped;
  final bool isGroup;
  final bool mentioned;
  final ValueChanged<ChatMessage> onLongPress;
  final void Function(ChatMessage, String) onReact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = message;
    final (nameColor, _) = AvatarTone.fromSeed(m.senderId ?? m.senderName ?? '').colorsOf(c);
    final showHeader = isGroup && !grouped;
    final sticker = m.kind == MessageKind.sticker && !m.deleted ? stickerByKey(m.content) : null;

    final bubble = sticker != null
        ? _StickerBubble(sticker: sticker, message: m, outgoing: false, onLongPress: onLongPress)
        : GestureDetector(
            onLongPress: m.deleted ? null : () => onLongPress(m),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 280),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              decoration: BoxDecoration(
                color: c.bgCard,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(grouped ? 18 : 4),
                  topRight: const Radius.circular(18),
                  bottomLeft: const Radius.circular(18),
                  bottomRight: const Radius.circular(18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (m.reply != null) _ReplyQuote(reply: m.reply!, onDark: false),
                  if (m.deleted)
                    Text(
                      'Pesan ini dihapus',
                      style: AppText.body.copyWith(color: c.textMuted, fontStyle: FontStyle.italic),
                    )
                  else
                    _MessageText(text: m.content ?? '', color: c.textPrimary, mentionColor: c.primary),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(formatTime(m.createdAt), style: AppText.small.copyWith(color: c.textMuted)),
                  ),
                ],
              ),
            ),
          );

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isGroup)
          SizedBox(
            width: 40,
            child: showHeader ? AppAvatar(name: m.senderName ?? '?', seed: m.senderId, size: 32) : null,
          ),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showHeader)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3, left: 2),
                  child: Text(m.senderName ?? 'Anggota', style: AppText.small.copyWith(color: nameColor)),
                ),
              bubble,
              _Reactions(message: m, myId: myId, onReact: onReact),
            ],
          ),
        ),
        const SizedBox(width: 40),
      ],
    );

    if (!mentioned) return row;
    // Mention disorot kuning ala Discord.
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 0, 6),
      decoration: BoxDecoration(
        color: c.soonBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border(left: BorderSide(color: c.soon, width: 3)),
      ),
      child: row,
    );
  }
}

class _OutgoingMessage extends StatelessWidget {
  const _OutgoingMessage({required this.message, required this.myId, required this.read, required this.onLongPress, required this.onReact});

  final ChatMessage message;
  final String myId;
  final bool read;
  final ValueChanged<ChatMessage> onLongPress;
  final void Function(ChatMessage, String) onReact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = message;
    final sticker = m.kind == MessageKind.sticker && !m.deleted ? stickerByKey(m.content) : null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const SizedBox(width: 56),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (sticker != null)
                _StickerBubble(sticker: sticker, message: m, outgoing: true, read: read, onLongPress: onLongPress)
              else
                GestureDetector(
                  onLongPress: m.deleted ? null : () => onLongPress(m),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 280),
                    padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
                    decoration: BoxDecoration(
                      color: m.deleted ? c.bgSubtle : c.primary,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(4),
                        bottomLeft: Radius.circular(18),
                        bottomRight: Radius.circular(18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (m.reply != null) _ReplyQuote(reply: m.reply!, onDark: true),
                        if (m.deleted)
                          Text(
                            'Kamu menghapus pesan ini',
                            style: AppText.body.copyWith(color: c.textMuted, fontStyle: FontStyle.italic),
                          )
                        else
                          _MessageText(text: m.content ?? '', color: c.onPrimary, mentionColor: c.onPrimary),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatTime(m.createdAt),
                              style: AppText.small.copyWith(color: m.deleted ? c.textMuted : c.onPrimary.withValues(alpha: 0.8)),
                            ),
                            if (!m.deleted) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.done_all_rounded,
                                size: 15,
                                color: read ? const Color(0xFF7FE3FF) : c.onPrimary.withValues(alpha: 0.7),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              _Reactions(message: m, myId: myId, onReact: onReact),
            ],
          ),
        ),
      ],
    );
  }
}

/// Stiker tampil tanpa gelembung (gaya Discord), dengan jam (dan centang untuk pesan sendiri).
class _StickerBubble extends StatelessWidget {
  const _StickerBubble({
    required this.sticker,
    required this.message,
    required this.outgoing,
    required this.onLongPress,
    this.read = false,
  });

  final Sticker sticker;
  final ChatMessage message;
  final bool outgoing;
  final bool read;
  final ValueChanged<ChatMessage> onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onLongPress: () => onLongPress(message),
      child: Column(
        crossAxisAlignment: outgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          StickerView(sticker: sticker),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(formatTime(message.createdAt), style: AppText.small.copyWith(color: c.textMuted)),
              if (outgoing) ...[const SizedBox(width: 4), Icon(Icons.done_all_rounded, size: 15, color: read ? c.sky : c.textMuted)],
            ],
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    required this.sending,
    required this.replyTo,
    required this.onCancelReply,
    required this.onSend,
    required this.onSticker,
    required this.onAttach,
  });

  final VoidCallback onSticker;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String placeholder;
  final bool sending;
  final ChatMessage? replyTo;
  final VoidCallback onCancelReply;
  final VoidCallback onSend;
  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canSend = controller.text.trim().isNotEmpty && !sending;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        boxShadow: const [BoxShadow(color: Color(0x14141826), blurRadius: 16, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (replyTo != null)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border(left: BorderSide(color: c.primary, width: 3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Membalas ${replyTo!.senderName ?? 'pesan'}', style: AppText.small.copyWith(color: c.primary)),
                          Text(
                            replyTo!.asReplyPreview().text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Batal membalas',
                      onPressed: onCancelReply,
                      icon: Icon(Icons.close_rounded, size: 18, color: c.textMuted),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                CircleIconButton(icon: Icons.add_rounded, tooltip: 'Lampirkan', size: 42, background: c.bgSubtle, onPressed: onAttach),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppText.body.copyWith(color: c.textPrimary),
                    decoration: InputDecoration(
                      hintText: placeholder,
                      hintMaxLines: 1,
                      filled: true,
                      fillColor: c.bgSubtle,
                      suffixIcon: IconButton(
                        tooltip: 'Stiker',
                        onPressed: onSticker,
                        icon: Icon(Icons.emoji_emotions_outlined, color: c.textSecondary),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide(color: c.primary, width: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleIconButton(
                  icon: Icons.send_rounded,
                  tooltip: 'Kirim',
                  size: 42,
                  background: canSend ? c.primary : c.bgSubtle,
                  foreground: canSend ? c.onPrimary : c.textMuted,
                  onPressed: canSend ? onSend : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.textSecondary.withValues(alpha: (((_ctrl.value * 3) - i) % 3) < 1 ? 1 : 0.3),
              ),
            ),
        ],
      ),
    );
  }
}
