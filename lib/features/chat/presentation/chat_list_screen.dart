import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../groups/presentation/group_widgets.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';

/// Layar "D1 · Pesan" di Figma: semua chat grup & pribadi.
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  int _filter = 0; // 0 semua, 1 grup, 2 pribadi, 3 belum dibaca

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.invalidate(conversationsProvider));
  }

  Future<void> _newChat() async {
    final c = context.colors;
    final repo = ref.read(chatRepositoryProvider);
    final partners = await repo.chatPartners();
    if (!mounted) return;
    if (partners.isEmpty) {
      showMessage(context, 'Gabung grup dulu untuk mulai chat dengan teman');
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: c.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (s) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(s).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text('Chat baru', style: AppText.h2.copyWith(color: c.textPrimary)),
              ),
              for (final (id, name) in partners)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: AppAvatar(name: name, seed: id, size: 40),
                  title: Text(name, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                  onTap: () => Navigator.of(s).pop(id),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    try {
      final cid = await repo.openPrivateChat(picked);
      ref.invalidate(conversationsProvider);
      if (mounted) context.push('/chat/$cid');
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final convs = ref.watch(conversationsProvider);
    final all = convs.value ?? const <ConversationSummary>[];
    final shown = switch (_filter) {
      1 => all.where((x) => x.isGroup).toList(),
      2 => all.where((x) => !x.isGroup).toList(),
      3 => all.where((x) => x.unread > 0).toList(),
      _ => all,
    };
    final unreadCount = all.where((x) => x.unread > 0).length;

    Widget chip(int i, String label) {
      final on = i == _filter;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: on,
          showCheckmark: false,
          onSelected: (_) => setState(() => _filter = i),
          labelStyle: AppText.caption.copyWith(color: on ? c.onPrimary : c.textSecondary),
          backgroundColor: c.bgCard,
          selectedColor: c.primary,
          side: BorderSide(color: on ? c.primary : c.border),
          shape: const StadiumBorder(),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: AppTopBar(
                title: 'Pesan',
                onBack: () => context.canPop() ? context.pop() : context.go('/'),
                actions: [
                  CircleIconButton(icon: Icons.edit_outlined, tooltip: 'Chat baru', background: c.primary, foreground: c.onPrimary, onPressed: _newChat),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(children: [chip(0, 'Semua'), chip(1, 'Grup'), chip(2, 'Pribadi'), chip(3, 'Belum dibaca · $unreadCount')]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(conversationsProvider);
                  await ref.read(conversationsProvider.future);
                },
                child: switch (convs) {
                  AsyncError(:final error) when all.isEmpty => ListView(children: [
                      Padding(padding: const EdgeInsets.all(24), child: Text(authErrorMessage(error), style: AppText.body.copyWith(color: c.textSecondary))),
                    ]),
                  _ when convs.isLoading && all.isEmpty => const Center(child: CircularProgressIndicator()),
                  _ when shown.isEmpty => ListView(children: [
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text('Belum ada percakapan di sini.', textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
                      ),
                    ]),
                  _ => ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (_, i) => _ConversationTile(
                        conv: shown[i],
                        onTap: () {
                          final x = shown[i];
                          context.push(x.isGroup && x.groupId != null ? '/groups/${x.groupId}?tab=chat' : '/chat/${x.id}');
                        },
                      ),
                    ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conv, required this.onTap});

  final ConversationSummary conv;
  final VoidCallback onTap;

  String _time(DateTime t) {
    final now = DateTime.now();
    if (t.year == now.year && t.month == now.month && t.day == now.day) return formatTime(t);
    if (now.difference(t).inDays < 2 && now.day - t.day == 1) return 'Kemarin';
    return formatDate(t).split(', ').last;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final x = conv;
    final unread = x.unread > 0;
    return Material(
      color: c.bgCard,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              x.isGroup ? GroupTile(name: x.title, color: x.groupColor, size: 48) : AppAvatar(name: x.title, seed: x.otherUserId, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(x.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                        ),
                        Text(_time(x.lastAt), style: AppText.small.copyWith(color: unread ? c.primary : c.textMuted)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            x.preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(color: unread ? c.textPrimary : c.textSecondary),
                          ),
                        ),
                        if (unread)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(AppRadius.full)),
                            child: Text('${x.unread}', style: AppText.small.copyWith(color: c.onPrimary)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
