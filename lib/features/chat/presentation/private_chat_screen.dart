import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import 'chat_view.dart';

/// Layar "D3 · Chat pribadi" di Figma.
class PrivateChatScreen extends ConsumerWidget {
  const PrivateChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final conv = (ref.watch(conversationsProvider).value ?? const <ConversationSummary>[])
        .where((x) => x.id == conversationId)
        .firstOrNull;
    final name = conv?.title ?? '…';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Kembali',
                    onPressed: () => context.canPop() ? context.pop() : context.go('/chats'),
                  ),
                  const SizedBox(width: 6),
                  // Ketuk nama/foto → Info kontak (seperti di WA).
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onTap: () => context.push('/chat/$conversationId/info'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Row(
                          children: [
                            AppAvatar(name: name, seed: conv?.otherUserId, size: 44),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: AppText.title.copyWith(color: c.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text('Ketuk untuk info kontak', style: AppText.caption.copyWith(color: c.textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  CircleIconButton(icon: Icons.call_outlined, tooltip: 'Panggilan suara', onPressed: () => showMessage(context, 'Panggilan hadir di Fase 6')),
                  const SizedBox(width: 8),
                  CircleIconButton(icon: Icons.videocam_outlined, tooltip: 'Video call', onPressed: () => showMessage(context, 'Video call hadir di Fase 6')),
                ],
              ),
            ),
            Expanded(child: ChatView(conversationId: conversationId, isGroup: false, placeholder: 'Tulis pesan ke $name')),
          ],
        ),
      ),
    );
  }
}
