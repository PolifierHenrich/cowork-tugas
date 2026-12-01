import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../auth/data/auth_repository.dart';
import '../../tasks/presentation/task_actions.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/chat_view.dart';
import '../../tasks/data/task_models.dart';
import '../../tasks/data/tasks_repository.dart';
import '../../tasks/presentation/task_card.dart';
import '../data/groups_repository.dart';

/// Ruang grup — layar "03 · Ruang Grup" di Figma dengan tab Chat / Tugas / File.
class GroupRoomScreen extends ConsumerStatefulWidget {
  const GroupRoomScreen({super.key, required this.groupId, this.initialTab = 1});

  final String groupId;

  /// 0 Chat, 1 Tugas, 2 File.
  final int initialTab;

  @override
  ConsumerState<GroupRoomScreen> createState() => _GroupRoomScreenState();
}

class _GroupRoomScreenState extends ConsumerState<GroupRoomScreen> {
  late int _tab = widget.initialTab; // 0 Chat, 1 Tugas, 2 File
  late final _pages = PageController(initialPage: widget.initialTab);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int i) {
    setState(() => _tab = i);
    _pages.animateToPage(i, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final group = ref.watch(groupProvider(widget.groupId));
    final g = group.value;

    if (group.hasError && g == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    group.error.toString().contains('0 rows') ? 'Kamu sudah tidak menjadi anggota grup ini.' : authErrorMessage(group.error!),
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: () => context.go('/'), child: const Text('Kembali ke Beranda')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/groups/${widget.groupId}/tasks/new'),
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              shape: const StadiumBorder(),
              icon: const Icon(Icons.add_rounded),
              label: Text('Tugas baru', style: AppText.bodyMedium),
            )
          : null,
      body: SafeArea(
        bottom: _tab != 0,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: AppTopBar(
                title: g?.name ?? '…',
                subtitle: g == null ? null : '${g.memberCount} anggota · ketuk untuk info',
                onTitleTap: () => context.push('/groups/${widget.groupId}/info'),
                onBack: () => context.canPop() ? context.pop() : context.go('/'),
                actions: [
                  CircleIconButton(icon: Icons.call_outlined, tooltip: 'Panggilan', onPressed: () => showMessage(context, 'Panggilan hadir di Fase 6')),
                  CircleIconButton(icon: Icons.info_outline_rounded, tooltip: 'Info grup', onPressed: () => context.push('/groups/${widget.groupId}/info')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: SegmentedTabs(labels: const ['Chat', 'Tugas', 'File'], index: _tab, onChanged: _goTo),
            ),
            // Geser kiri/kanan untuk pindah tab.
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _tab = i),
                children: [
                  switch (ref.watch(groupConversationIdProvider(widget.groupId))) {
                    AsyncData(:final value) => ChatView(conversationId: value, isGroup: true, placeholder: 'Kirim pesan ke ${g?.name ?? 'grup'}'),
                    AsyncError(:final error) => Center(child: Text(authErrorMessage(error), style: AppText.body.copyWith(color: c.textSecondary))),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                  _TasksTab(groupId: widget.groupId),
                  const _Placeholder(icon: Icons.folder_open_outlined, title: 'File grup', message: 'Semua file tugas dan chat dikumpulkan di sini. Hadir di Fase 4b.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tab pil (Chat / Tugas / File) — sama dengan "tabs" di Figma.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.bgCard, borderRadius: BorderRadius.circular(AppRadius.full)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i == index ? c.primary : Colors.transparent, borderRadius: BorderRadius.circular(AppRadius.full)),
                    child: Text(labels[i], style: AppText.bodyMedium.copyWith(color: i == index ? c.onPrimary : c.textSecondary)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TasksTab extends ConsumerStatefulWidget {
  const _TasksTab({required this.groupId});

  final String groupId;

  @override
  ConsumerState<_TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends ConsumerState<_TasksTab> {
  int _filter = 0; // 0 semua, 1 aktif, 2 selesai

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tasks = ref.watch(groupTasksProvider(widget.groupId));
    return switch (tasks) {
      AsyncError(:final error) => Center(child: Text(authErrorMessage(error), style: AppText.body.copyWith(color: c.textSecondary))),
      AsyncData(:final value) when value.isEmpty => _Placeholder(
          icon: Icons.checklist_rounded,
          title: 'Belum ada tugas',
          message: 'Buat tugas pertama, lalu bagi menjadi bagian-bagian untuk setiap anggota.',
          action: PrimaryButton(label: 'Buat tugas', icon: Icons.add_rounded, onPressed: () => context.push('/groups/${widget.groupId}/tasks/new')),
        ),
      AsyncData(:final value) => _buildList(context, value),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _buildList(BuildContext context, List<Task> all) {
    final c = context.colors;
    final myId = ref.watch(authRepositoryProvider).currentUser?.id;
    final iAmLeader = ref.watch(groupProvider(widget.groupId)).value?.iAmLeader ?? false;
    final active = all.where((t) => !t.isDone).toList();
    final done = all.where((t) => t.isDone).toList();
    final shown = switch (_filter) { 1 => active, 2 => done, _ => all };
    Widget chip(int i, String label) {
      final on = i == _filter;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: on,
          showCheckmark: false,
          onSelected: (_) => setState(() => _filter = i),
          labelStyle: AppText.caption.copyWith(color: on ? c.primary : c.textSecondary),
          backgroundColor: c.bgCard,
          selectedColor: c.primarySoft,
          side: BorderSide(color: on ? c.primarySoft : c.border),
          shape: const StadiumBorder(),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        refreshTasks(ref, groupId: widget.groupId);
        await ref.read(groupTasksProvider(widget.groupId).future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 96),
        children: [
          Row(children: [chip(0, 'Semua · ${all.length}'), chip(1, 'Aktif · ${active.length}'), chip(2, 'Selesai · ${done.length}')]),
          const SizedBox(height: 8),
          for (final t in shown) ...[
            TaskCard(
              task: t,
              showGroup: false,
              onTap: () => context.push('/task/${t.id}'),
              // Pembuat tugas atau ketua grup boleh menghapus (sesuai aturan RLS).
              onDelete: (t.createdById == myId || iAmLeader) ? () => confirmDeleteTask(context, ref, t) : null,
            ),
            const SizedBox(height: 12),
          ],
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 32),
              child: Text('Tidak ada tugas di sini.', textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
            ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.icon, required this.title, required this.message, this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: IconTile(icon: icon, size: 80, radius: 26)),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: AppText.h2.copyWith(color: c.textPrimary)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
          if (action != null) ...[const SizedBox(height: 20), action!],
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}
