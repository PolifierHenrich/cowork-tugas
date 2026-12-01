import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../auth/data/auth_repository.dart';
import '../../chat/data/chat_repository.dart';
import '../data/group_models.dart';
import '../data/groups_repository.dart';
import 'group_widgets.dart';
import 'invite_share.dart';

/// Layar "C4 · Info grup" di Figma: anggota, kode undangan, kelola grup.
class GroupInfoScreen extends ConsumerWidget {
  const GroupInfoScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final group = ref.watch(groupProvider(groupId));
    return Scaffold(
      body: SafeArea(
        child: switch (group) {
          AsyncData(:final value) => _GroupView(group: value),
          AsyncError(:final error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      error.toString().contains('0 rows') ? 'Kamu sudah tidak menjadi anggota grup ini.' : authErrorMessage(error),
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: c.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: () => context.go('/'), child: const Text('Kembali ke Beranda')),
                  ],
                ),
              ),
            ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _GroupView extends ConsumerStatefulWidget {
  const _GroupView({required this.group});

  final Group group;

  @override
  ConsumerState<_GroupView> createState() => _GroupViewState();
}

class _GroupViewState extends ConsumerState<_GroupView> {
  bool _busy = false;

  Group get g => widget.group;

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    setState(() => _busy = true);
    try {
      await action();
      refreshGroups(ref, g.id);
      if (mounted && done != null) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String body, String action, {bool danger = false}) async {
    final c = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: Text(action, style: TextStyle(color: danger ? c.revision : c.primary)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _leave(List<GroupMember> members, String myId) async {
    final repo = ref.read(groupsRepositoryProvider);
    if (g.iAmLeader) {
      final others = members.where((m) => m.userId != myId).toList();
      if (others.isEmpty) {
        if (!await _confirm('Hapus grup?', 'Kamu satu-satunya anggota. Grup "${g.name}" akan dihapus permanen.', 'Hapus', danger: true)) return;
        await _run(() => repo.deleteGroup(g.id));
        if (mounted) context.go('/');
        return;
      }
      final otherLeader = others.any((m) => m.role == GroupRole.ketua);
      if (!otherLeader) {
        final newLeader = await _pickNewLeader(others);
        if (newLeader == null) return;
        await _run(() => repo.transferLeadership(g.id, newLeader.userId));
      }
    } else {
      if (!await _confirm('Keluar dari grup?', 'Kamu tidak akan bisa melihat tugas & chat grup ini lagi.', 'Keluar', danger: true)) return;
    }
    await _run(() => repo.leave(g.id), done: 'Kamu keluar dari ${g.name}');
    if (mounted) context.go('/');
  }

  Future<GroupMember?> _pickNewLeader(List<GroupMember> others) {
    final c = context.colors;
    return showModalBottomSheet<GroupMember>(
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
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text('Tunjuk ketua baru', style: AppText.h2.copyWith(color: c.textPrimary)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Grup harus punya ketua sebelum kamu keluar.', style: AppText.caption.copyWith(color: c.textSecondary)),
            ),
            for (final m in others)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: AppAvatar(name: m.name, seed: m.userId, size: 40),
                title: Text(m.name, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                onTap: () => Navigator.of(s).pop(m),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _openChat(GroupMember m) async {
    try {
      final cid = await ref.read(chatRepositoryProvider).openPrivateChat(m.userId);
      ref.invalidate(conversationsProvider);
      if (mounted) context.push('/chat/$cid');
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    }
  }

  Future<void> _memberAction(String action, GroupMember m) async {
    final repo = ref.read(groupsRepositoryProvider);
    if (action == 'leader') {
      if (!await _confirm('Jadikan ${m.name} ketua?', 'Kamu akan menjadi anggota biasa.', 'Jadikan ketua')) return;
      await _run(() => repo.transferLeadership(g.id, m.userId), done: '${m.name} sekarang ketua');
    } else if (action == 'remove') {
      if (!await _confirm('Keluarkan ${m.name}?', '${m.name} tidak bisa lagi melihat grup ini.', 'Keluarkan', danger: true)) return;
      await _run(() => repo.removeMember(g.id, m.userId), done: '${m.name} dikeluarkan');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final members = ref.watch(groupMembersProvider(g.id));
    final myId = ref.watch(authRepositoryProvider).currentUser?.id ?? '';
    final list = members.value ?? const <GroupMember>[];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          child: AppTopBar(
            title: g.name,
            subtitle: '${g.memberCount} anggota',
            onBack: () => context.canPop() ? context.pop() : context.go('/groups/${g.id}'),
            actions: [
              CircleIconButton(icon: Icons.person_add_alt_outlined, tooltip: 'Undang anggota', onPressed: () => context.push('/groups/${g.id}/invite')),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              refreshGroups(ref, g.id);
              await ref.read(groupMembersProvider(g.id).future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              children: [
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Column(
                    children: [
                      GroupTile(name: g.name, color: g.color, size: 80),
                      const SizedBox(height: 12),
                      Text(g.name, textAlign: TextAlign.center, style: AppText.h2.copyWith(color: c.textPrimary)),
                      if (g.description != null && g.description!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(g.description!, textAlign: TextAlign.center, style: AppText.caption.copyWith(color: c.textSecondary)),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _QuickAction(icon: Icons.call_outlined, label: 'Suara', onTap: () => showMessage(context, 'Panggilan hadir di Fase 6')),
                          _QuickAction(icon: Icons.videocam_outlined, label: 'Video', onTap: () => showMessage(context, 'Video call hadir di Fase 6')),
                          _QuickAction(icon: Icons.person_add_alt_outlined, label: 'Undang', onTap: () => context.push('/groups/${g.id}/invite')),
                          _QuickAction(icon: Icons.ios_share_rounded, label: 'Bagikan', onTap: () => shareInvite(g)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Kartu kode undangan
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(AppRadius.lg)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kode undangan', style: AppText.caption.copyWith(color: c.onPrimary.withValues(alpha: 0.8))),
                            Text(g.prettyCode, style: AppText.h2.copyWith(color: c.onPrimary, letterSpacing: 1)),
                          ],
                        ),
                      ),
                      CircleIconButton(
                        icon: Icons.copy_rounded,
                        tooltip: 'Salin kode',
                        size: 40,
                        foreground: c.primary,
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: g.inviteCode));
                          if (context.mounted) showMessage(context, 'Kode disalin');
                        },
                      ),
                      const SizedBox(width: 8),
                      CircleIconButton(
                        icon: Icons.qr_code_rounded,
                        tooltip: 'Tampilkan QR',
                        size: 40,
                        foreground: c.primary,
                        onPressed: () => context.push('/groups/${g.id}/invite'),
                      ),
                    ],
                  ),
                ),
                if (g.iAmLeader)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (!await _confirm('Buat kode baru?', 'Kode dan QR lama tidak berlaku lagi.', 'Buat kode baru')) return;
                              await _run(() => ref.read(groupsRepositoryProvider).regenerateCode(g.id), done: 'Kode undangan diperbarui');
                            },
                      child: Text('Buat kode baru', style: AppText.caption.copyWith(color: c.primary)),
                    ),
                  ),
                const SizedBox(height: 8),
                AppCard(
                  color: c.primarySoft,
                  child: Row(
                    children: [
                      Icon(Icons.forum_outlined, color: c.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('Ketuk anggota untuk mengirim pesan pribadi.', style: AppText.caption.copyWith(color: c.primary)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                MediaLinksRow(onTap: () => showMessage(context, 'Media & dokumen hadir di Fase 4b')),
                const SizedBox(height: 20),
                SectionHeader('Anggota (${list.length})'),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: members.isLoading && list.isEmpty
                      ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                      : Column(
                          children: [
                            for (final m in list)
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                                onTap: m.userId == myId ? null : () => _openChat(m),
                                leading: AppAvatar(name: m.name, seed: m.userId, size: 40),
                                title: Text(
                                  m.userId == myId ? '${m.name} (kamu)' : m.name,
                                  style: AppText.bodyMedium.copyWith(color: c.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(m.role == GroupRole.ketua ? 'Ketua grup' : 'Anggota', style: AppText.caption.copyWith(color: c.textSecondary)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (m.role == GroupRole.ketua)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(AppRadius.full)),
                                        child: Text('Ketua', style: AppText.small.copyWith(color: c.primary)),
                                      ),
                                    if (g.iAmLeader && m.userId != myId)
                                      PopupMenuButton<String>(
                                        tooltip: 'Kelola ${m.name}',
                                        icon: Icon(Icons.more_horiz_rounded, color: c.textMuted),
                                        onSelected: (a) => _memberAction(a, m),
                                        itemBuilder: (_) => [
                                          if (m.role != GroupRole.ketua) const PopupMenuItem(value: 'leader', child: Text('Jadikan ketua')),
                                          PopupMenuItem(value: 'remove', child: Text('Keluarkan dari grup', style: TextStyle(color: c.revision))),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.revisionBg, foregroundColor: c.revision),
                  onPressed: _busy || list.isEmpty ? null : () => _leave(list, myId),
                  child: Text(g.iAmLeader && list.length == 1 ? 'Hapus grup' : 'Keluar dari grup'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        CircleIconButton(icon: icon, tooltip: label, size: 48, background: c.primarySoft, foreground: c.primary, onPressed: onTap),
        const SizedBox(height: 6),
        Text(label, style: AppText.caption.copyWith(color: c.textSecondary)),
      ],
    );
  }
}
