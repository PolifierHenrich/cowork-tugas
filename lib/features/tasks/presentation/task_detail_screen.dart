import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../auth/data/auth_repository.dart';
import '../../groups/presentation/group_widgets.dart';
import '../data/task_models.dart';
import '../data/tasks_repository.dart';
import 'task_card.dart';

/// Layar "04 · Detail Tugas" di Figma + alur E2 (Oke/Revisi), E3 (minta revisi), E4 (tugas selesai).
class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  RealtimeChannel? _channel;
  bool _busy = false;
  final _comment = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Perubahan dari anggota lain langsung terlihat tanpa refresh.
    _channel = ref.read(tasksRepositoryProvider).watchTask(widget.taskId, () {
      if (!mounted) return;
      ref.invalidate(taskProvider(widget.taskId));
      ref.invalidate(taskCommentsProvider(widget.taskId));
    });
  }

  @override
  void dispose() {
    final ch = _channel;
    if (ch != null) ref.read(tasksRepositoryProvider).unwatch(ch);
    _comment.dispose();
    super.dispose();
  }

  String get _myId => ref.read(authRepositoryProvider).currentUser?.id ?? '';

  Future<void> _run(Task t, Future<void> Function() action, {String? done}) async {
    setState(() => _busy = true);
    try {
      await action();
      refreshTasks(ref, taskId: t.id, groupId: t.groupId);
      if (mounted && done != null) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completeTask(Task t) async {
    final left = t.parts.length - t.doneCount;
    if (left > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Tandai tugas selesai?'),
          content: Text('Masih ada $left bagian yang belum selesai. Tetap tandai seluruh tugas selesai?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Batal')),
            TextButton(onPressed: () => Navigator.of(d).pop(true), child: const Text('Tetap selesaikan')),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _run(t, () => ref.read(tasksRepositoryProvider).setTaskDone(t.id, true));
    if (mounted) await _celebrate(t);
  }

  Future<void> _celebrate(Task t) {
    final c = context.colors;
    return showDialog<void>(
      context: context,
      builder: (d) => Dialog(
        backgroundColor: c.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(color: c.doneBg, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(color: c.done, shape: BoxShape.circle),
                    child: Icon(Icons.check_rounded, color: c.onPrimary, size: 56),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Tugas selesai! 🎉', textAlign: TextAlign.center, style: AppText.display.copyWith(color: c.textPrimary)),
              const SizedBox(height: 8),
              Text('${t.title} ditandai selesai. Kerja bagus, tim!', textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
              const SizedBox(height: 24),
              PrimaryButton(label: 'Mantap', onPressed: () => Navigator.of(d).pop()),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _askRevisionNote(TaskPart p) {
    final c = context.colors;
    final note = TextEditingController();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: c.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (s) => Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(s).viewInsets.bottom),
        child: StatefulBuilder(
          builder: (s, setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Minta revisi', style: AppText.h2.copyWith(color: c.textPrimary)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: c.bgSubtle, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Row(
                  children: [
                    AppAvatar(name: p.assigneeName ?? '?', seed: p.assigneeId, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.title, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                          Text(p.whoLabel, style: AppText.caption.copyWith(color: c.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Catatan revisi',
                controller: note,
                hint: 'Apa yang perlu diperbaiki?',
                textCapitalization: TextCapitalization.sentences,
                maxLines: 5,
                minLines: 3,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: c.soon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Catatan wajib diisi supaya temanmu tahu apa yang perlu diperbaiki.',
                        style: AppText.caption.copyWith(color: c.textSecondary)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.of(s).pop(), child: const Text('Batal'))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Kirim revisi',
                      onPressed: () {
                        if (note.text.trim().isEmpty) {
                          showMessage(context, 'Tulis catatan revisinya dulu');
                          return;
                        }
                        Navigator.of(s).pop(note.text.trim());
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(note.dispose);
  }

  Future<void> _openPart(Task t, TaskPart p) async {
    final c = context.colors;
    final myId = _myId;
    final repo = ref.read(tasksRepositoryProvider);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: c.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (s) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(p.title, style: AppText.h2.copyWith(color: c.textPrimary))),
                  StatusBadge(p.status.badge),
                ],
              ),
              const SizedBox(height: 4),
              Text(p.whoLabel, style: AppText.caption.copyWith(color: c.textSecondary)),
              if (p.completedAt != null && p.isDone)
                Text('Ditandai selesai ${timeAgo(p.completedAt!)}', style: AppText.caption.copyWith(color: c.textMuted)),
              if (p.feedback.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Riwayat tanggapan', style: AppText.caption.copyWith(color: c.textSecondary)),
                const SizedBox(height: 8),
                for (final f in p.feedback.reversed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(f.isRevision ? Icons.edit_note_rounded : Icons.thumb_up_alt_outlined, size: 18, color: f.isRevision ? c.revision : c.done),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            f.isRevision ? '${f.userName} minta revisi: "${f.note ?? ''}"' : '${f.userName} bilang oke',
                            style: AppText.caption.copyWith(color: c.textPrimary),
                          ),
                        ),
                        Text(timeAgo(f.createdAt), style: AppText.small.copyWith(color: c.textMuted)),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              if (!p.isDone)
                PrimaryButton(label: 'Tandai selesai', icon: Icons.check_rounded, onPressed: () => Navigator.of(s).pop('done'))
              else if (p.completedById == myId)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: c.bgSubtle, borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: Text('Kamu yang menandai bagian ini selesai. Tunggu tanggapan dari anggota lain.',
                      textAlign: TextAlign.center, style: AppText.caption.copyWith(color: c.textSecondary)),
                )
              else
                Row(
                  children: [
                    Expanded(child: SoftButton(label: 'Perlu revisi', onPressed: () => Navigator.of(s).pop('revise'))),
                    const SizedBox(width: 12),
                    Expanded(child: PrimaryButton(label: 'Oke, sudah pas', onPressed: () => Navigator.of(s).pop('ok'))),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'done':
        await _run(t, () => repo.completePart(p.id), done: '${p.title} ditandai selesai');
      case 'ok':
        await _run(t, () => repo.reviewPart(p.id, approve: true), done: 'Tanggapan terkirim');
      case 'revise':
        final note = await _askRevisionNote(p);
        if (note != null && mounted) await _run(t, () => repo.reviewPart(p.id, approve: false, note: note), done: 'Permintaan revisi terkirim');
    }
  }

  Future<void> _sendComment(Task t) async {
    final text = _comment.text.trim();
    if (text.isEmpty) return;
    _comment.clear();
    FocusScope.of(context).unfocus();
    await _run(t, () => ref.read(tasksRepositoryProvider).addComment(t.id, text));
  }

  Future<void> _delete(Task t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('"${t.title}" beserta semua bagian dan komentarnya akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.of(d).pop(true), child: Text('Hapus', style: TextStyle(color: context.colors.revision))),
        ],
      ),
    );
    if (ok != true) return;
    await _run(t, () => ref.read(tasksRepositoryProvider).deleteTask(t.id), done: 'Tugas dihapus');
    if (mounted) context.canPop() ? context.pop() : context.go('/groups/${t.groupId}');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final task = ref.watch(taskProvider(widget.taskId));
    return Scaffold(
      body: SafeArea(
        child: switch (task) {
          AsyncData(:final value) => _buildTask(context, value),
          AsyncError(:final error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error.toString().contains('0 rows') ? 'Tugas ini sudah dihapus.' : authErrorMessage(error),
                        textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: () => context.canPop() ? context.pop() : context.go('/'), child: const Text('Kembali')),
                  ],
                ),
              ),
            ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _buildTask(BuildContext context, Task t) {
    final c = context.colors;
    final (gFg, gBg) = groupColors(t.groupColor, c);
    final comments = ref.watch(taskCommentsProvider(t.id)).value ?? const <TaskComment>[];
    final late = t.deadline != null && !t.isDone && isOverdue(t.deadline!);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          child: AppTopBar(
            title: 'Detail tugas',
            centerTitle: true,
            onBack: () => context.canPop() ? context.pop() : context.go('/groups/${t.groupId}'),
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Lainnya',
                icon: Icon(Icons.more_horiz_rounded, color: c.textPrimary),
                onSelected: (v) {
                  if (v == 'group') context.push('/groups/${t.groupId}');
                  if (v == 'delete') _delete(t);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'group', child: Text('Buka grup')),
                  if (t.createdById == _myId) PopupMenuItem(value: 'delete', child: Text('Hapus tugas', style: TextStyle(color: c.revision))),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              refreshTasks(ref, taskId: t.id, groupId: t.groupId);
              await ref.read(taskProvider(t.id).future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              children: [
                if (t.isDone) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: c.doneBg, borderRadius: BorderRadius.circular(AppRadius.lg)),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(color: c.done, shape: BoxShape.circle),
                          child: Icon(Icons.check_rounded, color: c.onPrimary, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Tugas selesai', style: AppText.title.copyWith(color: c.done)),
                              if (t.completedAt != null)
                                Text('Ditandai ${timeAgo(t.completedAt!)}', style: AppText.caption.copyWith(color: c.done)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: gBg, borderRadius: BorderRadius.circular(AppRadius.full)),
                        child: Text(t.groupName, style: AppText.small.copyWith(color: gFg)),
                      ),
                      const SizedBox(height: 12),
                      Text(t.title, style: AppText.h2.copyWith(color: c.textPrimary)),
                      if (t.description != null) ...[
                        const SizedBox(height: 8),
                        Text(t.description!, style: AppText.body.copyWith(color: c.textSecondary)),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          if (t.deadline != null)
                            _Meta(
                              icon: Icons.event_outlined,
                              text: '${formatDateTime(t.deadline!)}${t.isDone ? '' : ' · ${relativeDeadline(t.deadline!)}'}',
                              color: late ? c.revision : null,
                            ),
                          _Meta(icon: Icons.person_outline_rounded, text: 'Dibuat ${t.createdByName ?? 'anggota'}'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(AppRadius.lg)),
                  child: Row(
                    children: [
                      ProgressRing(value: t.progress, color: t.isDone ? c.done : c.primary),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Progres tugas', style: AppText.title.copyWith(color: c.textPrimary)),
                            Text(t.progressLabel, style: AppText.caption.copyWith(color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Bagian tugas', style: AppText.h2.copyWith(color: c.textPrimary)),
                const SizedBox(height: 4),
                Text('Ketuk bagian untuk menandai selesai atau memberi tanggapan.', style: AppText.caption.copyWith(color: c.textSecondary)),
                const SizedBox(height: 10),
                for (final p in t.parts) ...[
                  _PartTile(part: p, onTap: _busy ? null : () => _openPart(t, p)),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 16),
                Text('Komentar (${comments.length})', style: AppText.h2.copyWith(color: c.textPrimary)),
                const SizedBox(height: 10),
                for (final cm in comments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppAvatar(name: cm.userName, seed: cm.userId, size: 32),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                            decoration: BoxDecoration(
                              color: c.bgCard,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(16),
                                bottomLeft: Radius.circular(16),
                                bottomRight: Radius.circular(16),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(cm.userName, style: AppText.small.copyWith(color: c.primary))),
                                    Text(timeAgo(cm.createdAt), style: AppText.small.copyWith(color: c.textMuted)),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(cm.content, style: AppText.body.copyWith(color: c.textPrimary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _comment,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 1,
                        maxLines: 4,
                        style: AppText.body.copyWith(color: c.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Tulis komentar…',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.full), borderSide: BorderSide(color: c.border)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.full), borderSide: BorderSide(color: c.border)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.full), borderSide: BorderSide(color: c.primary, width: 2)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleIconButton(icon: Icons.send_rounded, tooltip: 'Kirim komentar', background: c.primary, foreground: c.onPrimary, onPressed: () => _sendComment(t)),
                  ],
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          decoration: BoxDecoration(
            color: c.bgCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
            boxShadow: const [BoxShadow(color: Color(0x14141826), blurRadius: 16, offset: Offset(0, -2))],
          ),
          child: t.isDone
              ? OutlinedButton.icon(
                  onPressed: _busy ? null : () => _run(t, () => ref.read(tasksRepositoryProvider).setTaskDone(t.id, false), done: 'Tugas dibuka kembali'),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Buka kembali'),
                )
              : PrimaryButton(label: 'Tugas selesai', icon: Icons.task_alt_rounded, loading: _busy, onPressed: () => _completeTask(t)),
        ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final col = color ?? context.colors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: col),
        const SizedBox(width: 6),
        Text(text, style: AppText.caption.copyWith(color: col)),
      ],
    );
  }
}

class _PartTile extends StatelessWidget {
  const _PartTile({required this.part, required this.onTap});

  final TaskPart part;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final p = part;
    final revision = p.status == PartStatus.perluRevisi ? p.latestRevision : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: c.bgCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md), side: BorderSide(color: c.border)),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  AppAvatar(name: p.assigneeName ?? '?', seed: p.assigneeId, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                        Text(p.whoLabel, style: AppText.caption.copyWith(color: c.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(p.status.badge),
                ],
              ),
            ),
          ),
        ),
        if (revision != null)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: c.revisionBg, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline_rounded, size: 16, color: c.revision),
                const SizedBox(width: 8),
                Expanded(child: Text('${revision.note ?? ''} — ${revision.userName}', style: AppText.caption.copyWith(color: c.revision))),
              ],
            ),
          ),
      ],
    );
  }
}
