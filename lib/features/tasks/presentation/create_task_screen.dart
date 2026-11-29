import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../groups/data/group_models.dart';
import '../../groups/data/groups_repository.dart';
import '../data/task_models.dart';
import '../data/tasks_repository.dart';

/// Layar "E1 · Buat tugas" di Figma.
class CreateTaskScreen extends ConsumerStatefulWidget {
  const CreateTaskScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _PartRow {
  _PartRow({String title = ''}) : controller = TextEditingController(text: title);

  final TextEditingController controller;
  String? assigneeId;
}

class _CreateTaskScreenState extends ConsumerState<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final List<_PartRow> _parts = [_PartRow()];
  DateTime? _deadline;
  bool _loading = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    for (final p in _parts) {
      p.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final initial = _deadline ?? DateTime(now.year, now.month, now.day + 7, 23, 59);
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      helpText: 'Pilih tanggal deadline',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: 'Pilih jam deadline',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (!mounted) return;
    final t = time ?? const TimeOfDay(hour: 23, minute: 59);
    setState(() => _deadline = DateTime(date.year, date.month, date.day, t.hour, t.minute));
  }

  Future<void> _pickAssignee(_PartRow row, List<GroupMember> members) async {
    final c = context.colors;
    final picked = await showModalBottomSheet<String>(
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
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Siapa yang mengerjakan?', style: AppText.h2.copyWith(color: c.textPrimary)),
            ),
            for (final m in members)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: AppAvatar(name: m.name, seed: m.userId, size: 40),
                title: Text(m.name, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                trailing: row.assigneeId == m.userId ? Icon(Icons.check_rounded, color: c.primary) : null,
                onTap: () => Navigator.of(s).pop(m.userId),
              ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const IconTile(icon: Icons.person_off_outlined, size: 40, radius: 20),
              title: Text('Belum ditentukan', style: AppText.bodyMedium.copyWith(color: c.textSecondary)),
              onTap: () => Navigator.of(s).pop(''),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() => row.assigneeId = picked.isEmpty ? null : picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final parts = _parts
        .where((p) => p.controller.text.trim().isNotEmpty)
        .map((p) => PartDraft(title: p.controller.text, assigneeId: p.assigneeId))
        .toList();
    if (parts.isEmpty) {
      showMessage(context, 'Tambahkan minimal satu bagian tugas');
      return;
    }
    setState(() => _loading = true);
    try {
      final id = await ref.read(tasksRepositoryProvider).createTask(
            groupId: widget.groupId,
            title: _title.text.trim(),
            description: _desc.text.trim(),
            deadline: _deadline,
            parts: parts,
          );
      refreshTasks(ref, groupId: widget.groupId);
      if (!mounted) return;
      showMessage(context, 'Tugas dibuat');
      context.pushReplacement('/task/$id');
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final group = ref.watch(groupProvider(widget.groupId)).value;
    final members = ref.watch(groupMembersProvider(widget.groupId)).value ?? const <GroupMember>[];
    String? nameOf(String? id) => id == null ? null : members.where((m) => m.userId == id).firstOrNull?.name;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: AppTopBar(title: 'Tugas baru', subtitle: group?.name, onBack: () => context.pop()),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  children: [
                    AppTextField(
                      label: 'Judul tugas',
                      controller: _title,
                      hint: 'Laporan Perancangan ERD',
                      icon: Icons.edit_note_rounded,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Judul tugas wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    Text('Deadline', style: AppText.caption.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 8),
                    Material(
                      color: c.bgCard,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md), side: BorderSide(color: c.border, width: 1.5)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        onTap: _pickDeadline,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                          child: Row(
                            children: [
                              Icon(Icons.event_outlined, size: 20, color: _deadline == null ? c.textMuted : c.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _deadline == null ? 'Pilih tanggal & jam' : '${formatDateTime(_deadline!)} · ${relativeDeadline(_deadline!)}',
                                  style: AppText.body.copyWith(color: _deadline == null ? c.textMuted : c.textPrimary),
                                ),
                              ),
                              if (_deadline != null)
                                IconButton(
                                  tooltip: 'Hapus deadline',
                                  icon: Icon(Icons.close_rounded, size: 18, color: c.textMuted),
                                  onPressed: () => setState(() => _deadline = null),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Deskripsi (opsional)',
                      controller: _desc,
                      hint: 'Petunjuk dari dosen, format pengumpulan, dll.',
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 4,
                      minLines: 2,
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(child: Text('Bagian tugas', style: AppText.title.copyWith(color: c.textPrimary))),
                        Text('${_parts.length} bagian', style: AppText.caption.copyWith(color: c.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Bagi tugas per anggota. Siapa pun tetap bisa menandai bagian mana pun selesai.',
                        style: AppText.caption.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 10),
                    for (var i = 0; i < _parts.length; i++) ...[
                      _PartEditor(
                        index: i,
                        row: _parts[i],
                        assigneeName: nameOf(_parts[i].assigneeId),
                        onPickAssignee: () => _pickAssignee(_parts[i], members),
                        onRemove: _parts.length == 1
                            ? null
                            : () => setState(() {
                                  _parts.removeAt(i).controller.dispose();
                                }),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.primary,
                        backgroundColor: Colors.transparent,
                        side: BorderSide(color: c.primary.withValues(alpha: 0.5), width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () => setState(() => _parts.add(_PartRow())),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Tambah bagian'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: PrimaryButton(label: 'Simpan tugas', loading: _loading, onPressed: _submit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartEditor extends StatelessWidget {
  const _PartEditor({required this.index, required this.row, required this.assigneeName, required this.onPickAssignee, this.onRemove});

  final int index;
  final _PartRow row;
  final String? assigneeName;
  final VoidCallback onPickAssignee;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(8)),
            child: Text('${index + 1}', style: AppText.small.copyWith(color: c.primary)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: row.controller,
              textCapitalization: TextCapitalization.sentences,
              style: AppText.bodyMedium.copyWith(color: c.textPrimary),
              decoration: InputDecoration(
                hintText: 'Bab ${index + 1} — …',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
            ),
          ),
          Tooltip(
            message: assigneeName == null ? 'Pilih penanggung jawab' : 'Dikerjakan $assigneeName',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPickAssignee,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: assigneeName == null
                    ? Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.border, width: 1.5)),
                        child: Icon(Icons.person_add_alt_outlined, size: 16, color: c.textMuted),
                      )
                    : AppAvatar(name: assigneeName!, seed: row.assigneeId, size: 32),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Hapus bagian',
            onPressed: onRemove,
            icon: Icon(Icons.close_rounded, size: 18, color: onRemove == null ? c.border : c.textMuted),
          ),
        ],
      ),
    );
  }
}
