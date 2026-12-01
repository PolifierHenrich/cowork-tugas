import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../auth/data/auth_repository.dart';
import 'task_actions.dart';
import '../../groups/presentation/group_room_screen.dart';
import '../data/task_models.dart';
import '../data/tasks_repository.dart';
import 'task_card.dart';

/// Tab "Tugas" — layar "B1 · Semua tugas" di Figma: tugas dari semua grup.
class MyTasksScreen extends ConsumerStatefulWidget {
  const MyTasksScreen({super.key});

  @override
  ConsumerState<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends ConsumerState<MyTasksScreen> {
  int _tab = 0; // 0 aktif, 1 selesai

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tasks = ref.watch(myTasksProvider);
    final all = tasks.value ?? const <Task>[];
    final active = all.where((t) => !t.isDone).toList();
    final done = all.where((t) => t.isDone).toList()
      ..sort((a, b) => (b.completedAt ?? DateTime(0)).compareTo(a.completedAt ?? DateTime(0)));
    final revision = active.where((t) => t.revisionCount > 0).length;
    final shown = _tab == 0 ? active : done;
    final groupCount = all.map((t) => t.groupId).toSet().length;
    final myId = ref.watch(authRepositoryProvider).currentUser?.id;

    // Kelompokkan tugas aktif per tanggal deadline.
    final sections = <String, List<Task>>{};
    for (final t in shown) {
      final key = _tab == 1
          ? 'Sudah selesai'
          : t.deadline == null
              ? 'Tanpa deadline'
              : isOverdue(t.deadline!)
                  ? 'Terlambat'
                  : formatDate(t.deadline!);
      sections.putIfAbsent(key, () => []).add(t);
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myTasksProvider);
            await ref.read(myTasksProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            children: [
              Text('Tugas saya', style: AppText.h1.copyWith(color: c.textPrimary)),
              Text('${active.length} tugas aktif dari $groupCount grup', style: AppText.caption.copyWith(color: c.textSecondary)),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Stat(value: '${active.length}', label: 'Aktif', fg: c.primary, bg: c.primarySoft),
                  const SizedBox(width: 10),
                  _Stat(value: '$revision', label: 'Perlu revisi', fg: c.revision, bg: c.revisionBg),
                  const SizedBox(width: 10),
                  _Stat(value: '${done.length}', label: 'Selesai', fg: c.done, bg: c.doneBg),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedTabs(labels: const ['Aktif', 'Selesai'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
              const SizedBox(height: 16),
              if (tasks.isLoading && all.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
              if (tasks.hasError && all.isEmpty) Text(authErrorMessage(tasks.error!), style: AppText.body.copyWith(color: c.textSecondary)),
              if (!tasks.isLoading && shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Column(
                    children: [
                      IconTile(icon: _tab == 0 ? Icons.celebration_outlined : Icons.checklist_rounded, size: 72, radius: 24),
                      const SizedBox(height: 12),
                      Text(_tab == 0 ? 'Tidak ada tugas aktif' : 'Belum ada tugas selesai', style: AppText.h2.copyWith(color: c.textPrimary)),
                      const SizedBox(height: 4),
                      Text(
                        _tab == 0 ? 'Buat tugas dari ruang grup, lewat tombol + di bawah.' : 'Tugas yang ditandai selesai akan muncul di sini.',
                        textAlign: TextAlign.center,
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              for (final entry in sections.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 4),
                  child: Text(
                    entry.key,
                    style: AppText.title.copyWith(color: entry.key == 'Terlambat' ? c.revision : c.textSecondary),
                  ),
                ),
                for (final t in entry.value) ...[
                  TaskCard(
                    task: t,
                    onTap: () => context.push('/task/${t.id}'),
                    onDelete: t.createdById == myId ? () => confirmDeleteTask(context, ref, t) : null,
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.fg, required this.bg});

  final String value;
  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.lg)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: AppText.h1.copyWith(color: fg)),
            Text(label, style: AppText.caption.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}
