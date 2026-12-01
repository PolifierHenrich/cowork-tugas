import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../auth/data/profile_repository.dart';
import '../../chat/data/chat_repository.dart';
import '../../groups/data/group_models.dart';
import '../../groups/data/groups_repository.dart';
import '../../groups/presentation/group_widgets.dart';
import '../../tasks/data/task_models.dart';
import '../../tasks/data/tasks_repository.dart';
import '../../tasks/presentation/deadline_highlight.dart';
import '../../tasks/presentation/task_card.dart';

/// Beranda: undangan masuk + daftar grup. Kosong → layar "B5 · Beranda (kosong)".
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _busyInvite;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi,';
    if (h < 15) return 'Selamat siang,';
    if (h < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  Future<void> _respond(GroupInvite invite, bool accept) async {
    setState(() => _busyInvite = invite.id);
    try {
      await ref.read(groupsRepositoryProvider).respondInvite(invite.id, accept: accept);
      refreshGroups(ref);
      if (!mounted) return;
      if (accept) {
        showMessage(context, 'Kamu bergabung ke ${invite.groupName}');
        context.push('/groups/${invite.groupId}');
      } else {
        showMessage(context, 'Undangan ditolak');
      }
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busyInvite = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final profile = ref.watch(myProfileProvider).value;
    final groups = ref.watch(myGroupsProvider);
    final invites = ref.watch(myInvitesProvider).value ?? const <GroupInvite>[];
    final activeTasks = (ref.watch(myTasksProvider).value ?? const <Task>[]).where((t) => !t.isDone).toList();
    final highlight = activeTasks.where((t) => t.deadline != null).firstOrNull ?? activeTasks.firstOrNull;
    final otherTasks = activeTasks.where((t) => t != highlight).take(3).toList();

    final header = Row(
      children: [
        AppAvatar(name: profile?.name ?? '…', seed: profile?.id, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting(), style: AppText.caption.copyWith(color: c.textSecondary)),
              Text(profile?.name ?? '…', style: AppText.h2.copyWith(color: c.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        CircleIconButton(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: 'Pesan',
          showDot: ref.watch(totalUnreadProvider) > 0,
          onPressed: () => context.push('/chats'),
        ),
        const SizedBox(width: 8),
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifikasi',
          showDot: invites.isNotEmpty,
          onPressed: () => showMessage(context, 'Notifikasi hadir di Fase 5'),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: switch (groups) {
          AsyncError(:final error) => _ErrorView(message: authErrorMessage(error), onRetry: () => refreshGroups(ref)),
          AsyncData(:final value) when value.isEmpty && invites.isEmpty => Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header, const Expanded(child: _EmptyState())]),
            ),
          AsyncData(:final value) => RefreshIndicator(
              onRefresh: () async {
                refreshGroups(ref);
                ref.invalidate(myTasksProvider);
                ref.invalidate(conversationsProvider);
                await ref.read(myGroupsProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                children: [
                  header,
                  if (invites.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    SectionHeader('Undangan untukmu (${invites.length})'),
                    const SizedBox(height: 8),
                    for (final inv in invites) ...[
                      InviteCard(
                        invite: inv,
                        busy: _busyInvite == inv.id,
                        onAccept: () => _respond(inv, true),
                        onDecline: () => _respond(inv, false),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                  if (highlight != null) ...[
                    const SizedBox(height: 20),
                    DeadlineHighlight(task: highlight, onTap: () => context.push('/task/${highlight.id}')),
                  ],
                  const SizedBox(height: 24),
                  SectionHeader('Grup kamu', action: 'Gabung grup', onAction: () => context.push('/groups/join')),
                  const SizedBox(height: 8),
                  if (value.isEmpty)
                    Text('Kamu belum punya grup. Terima undangan di atas atau buat grup baru.',
                        style: AppText.body.copyWith(color: c.textSecondary)),
                  for (final g in value) ...[
                    GroupCard(group: g, onTap: () => context.push('/groups/${g.id}')),
                    const SizedBox(height: 10),
                  ],
                  if (otherTasks.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SectionHeader('Tugas aktif', action: 'Lihat semua', onAction: () => context.go('/tasks')),
                    const SizedBox(height: 8),
                    for (final t in otherTasks) ...[
                      TaskCard(task: t, onTap: () => context.push('/task/${t.id}')),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ),
            ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: SizedBox(
            width: 240,
            height: 190,
            child: Stack(
              children: [
                Positioned(
                  left: 35,
                  top: 10,
                  child: Container(width: 170, height: 170, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle)),
                ),
                Positioned(left: 80, top: 55, child: IconTile(icon: Icons.groups_rounded, size: 80, radius: 26, background: c.primary, foreground: c.onPrimary)),
                Positioned(left: 6, top: 120, child: IconTile(icon: Icons.checklist_rounded, size: 44, radius: 14, background: c.doneBg, foreground: c.done)),
                Positioned(left: 190, top: 18, child: IconTile(icon: Icons.chat_bubble_outline_rounded, size: 44, radius: 14, background: c.skyBg, foreground: c.sky)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Belum ada grup', textAlign: TextAlign.center, style: AppText.h1.copyWith(color: c.textPrimary)),
        const SizedBox(height: 8),
        Text(
          'Buat grup untuk tugas kelompokmu, atau gabung lewat kode undangan dari teman.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: c.textSecondary),
        ),
        const Spacer(),
        PrimaryButton(label: 'Buat grup baru', icon: Icons.group_add_outlined, onPressed: () => context.push('/groups/new')),
        const SizedBox(height: 12),
        SoftButton(label: 'Gabung dengan kode', icon: Icons.qr_code_scanner_rounded, onPressed: () => context.push('/groups/join')),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
