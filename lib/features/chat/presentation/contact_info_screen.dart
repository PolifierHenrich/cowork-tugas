import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../../groups/data/group_models.dart';
import '../../groups/presentation/group_widgets.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';

/// "Info kontak" — dibuka dengan mengetuk nama di chat pribadi (seperti di WA).
class ContactInfoScreen extends ConsumerWidget {
  const ContactInfoScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final conv = (ref.watch(conversationsProvider).value ?? const <ConversationSummary>[])
        .where((x) => x.id == conversationId)
        .firstOrNull;
    final otherId = conv?.otherUserId;
    final name = conv?.title ?? '…';
    final groups = otherId == null ? const <Group>[] : (ref.watch(sharedGroupsProvider(otherId)).value ?? const <Group>[]);

    Widget action(IconData icon, String label, VoidCallback onTap) => Column(
          children: [
            Material(
              color: c.bgSubtle,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                onTap: onTap,
                child: SizedBox(width: 76, height: 56, child: Icon(icon, color: c.primary)),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: AppText.caption.copyWith(color: c.textPrimary)),
          ],
        );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  IconButton(tooltip: 'Tutup', icon: Icon(Icons.close_rounded, color: c.textPrimary), onPressed: () => context.pop()),
                  const SizedBox(width: 4),
                  Text('Info kontak', style: AppText.title.copyWith(color: c.textPrimary)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  Center(child: AppAvatar(name: name, seed: otherId, size: 120)),
                  const SizedBox(height: 16),
                  Text(name, textAlign: TextAlign.center, style: AppText.h1.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 4),
                  Text(
                    groups.isEmpty ? 'Kontak' : 'Teman di ${groups.length} grup yang sama',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      action(Icons.call_outlined, 'Suara', () => showMessage(context, 'Panggilan hadir di Fase 6')),
                      const SizedBox(width: 16),
                      action(Icons.videocam_outlined, 'Video', () => showMessage(context, 'Video call hadir di Fase 6')),
                      const SizedBox(width: 16),
                      action(Icons.search_rounded, 'Cari', () => showMessage(context, 'Cari pesan segera hadir')),
                    ],
                  ),
                  const SizedBox(height: 24),
                  MediaLinksRow(onTap: () => showMessage(context, 'Media & dokumen hadir di Fase 4b')),
                  const SizedBox(height: 20),
                  if (groups.isNotEmpty) ...[
                    SectionHeader('${groups.length} grup yang sama'),
                    const SizedBox(height: 8),
                    for (final g in groups) ...[
                      GroupCard(group: g, onTap: () => context.push('/groups/${g.id}')),
                      const SizedBox(height: 8),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
