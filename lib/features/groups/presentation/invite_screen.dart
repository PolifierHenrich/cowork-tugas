import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../../contacts/data/contacts_repository.dart';
import '../data/group_models.dart';
import '../data/groups_repository.dart';
import 'invite_share.dart';

/// Layar "C5 · Undang anggota" di Figma: QR, kode, bagikan, dan undang dari kontak.
class InviteScreen extends ConsumerWidget {
  const InviteScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(groupProvider(groupId));
    return Scaffold(
      body: SafeArea(
        child: switch (group) {
          AsyncData(:final value) => _InviteView(group: value),
          AsyncError(:final error) => Center(child: Text(authErrorMessage(error))),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _InviteView extends ConsumerStatefulWidget {
  const _InviteView({required this.group});

  final Group group;

  @override
  ConsumerState<_InviteView> createState() => _InviteViewState();
}

class _InviteViewState extends ConsumerState<_InviteView> {
  List<MatchedContact>? _matches;
  Set<String> _pending = {};
  final Set<String> _inviting = {};
  bool _loadingContacts = false;

  Group get g => widget.group;

  Future<void> _findContacts() async {
    final repo = ref.read(contactsRepositoryProvider);
    setState(() => _loadingContacts = true);
    try {
      if (!await repo.requestPermission()) {
        if (mounted) showMessage(context, 'Izin kontak ditolak. Kamu tetap bisa mengundang lewat kode atau QR.');
        return;
      }
      final matches = await repo.syncAndMatch();
      final pending = await ref.read(groupsRepositoryProvider).pendingInviteeIds(g.id);
      if (mounted) {
        setState(() {
          _matches = matches;
          _pending = pending;
        });
      }
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loadingContacts = false);
    }
  }

  Future<void> _invite(MatchedContact m) async {
    setState(() => _inviting.add(m.userId));
    try {
      await ref.read(groupsRepositoryProvider).inviteUser(groupId: g.id, userId: m.userId);
      if (mounted) {
        setState(() => _pending.add(m.userId));
        showMessage(context, 'Undangan terkirim ke ${m.name}');
      }
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        if (mounted) setState(() => _pending.add(m.userId));
      } else if (mounted) {
        showMessage(context, authErrorMessage(e));
      }
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _inviting.remove(m.userId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final memberIds = (ref.watch(groupMembersProvider(g.id)).value ?? const []).map((m) => m.userId).toSet();
    final smallBtn = FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 16), textStyle: AppText.caption);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          child: AppTopBar(title: 'Undang anggota', subtitle: g.name, onBack: () => context.canPop() ? context.pop() : context.go('/groups/${g.id}')),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: c.bgCard, border: Border.all(color: c.border), borderRadius: BorderRadius.circular(AppRadius.lg)),
                      child: QrImageView(
                        data: g.inviteLink,
                        size: 180,
                        eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: c.primary),
                        dataModuleStyle: QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: c.textPrimary),
                        semanticsLabel: 'Kode QR undangan grup ${g.name}',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Kode undangan', style: AppText.caption.copyWith(color: c.textSecondary)),
                    Text(g.prettyCode, style: AppText.h1.copyWith(color: c.primary, letterSpacing: 2)),
                    const SizedBox(height: 4),
                    Text('Minta temanmu scan QR ini atau masukkan kodenya.', textAlign: TextAlign.center, style: AppText.caption.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SoftButton(
                            label: 'Salin kode',
                            icon: Icons.copy_rounded,
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: g.inviteCode));
                              if (context.mounted) showMessage(context, 'Kode disalin');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: PrimaryButton(label: 'Bagikan', icon: Icons.ios_share_rounded, onPressed: () => shareInvite(g))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: Text('Dari kontakmu', style: AppText.title.copyWith(color: c.textPrimary))),
                  if (_matches != null) Text('${_matches!.length} teman', style: AppText.caption.copyWith(color: c.textSecondary)),
                ],
              ),
              const SizedBox(height: 8),
              if (_matches == null)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const IconTile(icon: Icons.contacts_outlined, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Temukan teman yang sudah memakai Cowork Tugas dari kontak HP-mu.',
                              style: AppText.caption.copyWith(color: c.textSecondary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 14, color: c.textMuted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text('Nomor di-hash di HP-mu sebelum dikirim, tidak disimpan mentah.', style: AppText.small.copyWith(color: c.textMuted)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SoftButton(label: _loadingContacts ? 'Mencari…' : 'Cari dari kontak', icon: Icons.search_rounded, onPressed: _loadingContacts ? null : _findContacts),
                    ],
                  ),
                )
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: _matches!.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text('Belum ada kontakmu yang memakai Cowork Tugas. Ajak mereka lewat WhatsApp di bawah.',
                              style: AppText.caption.copyWith(color: c.textSecondary)),
                        )
                      : Column(
                          children: [
                            for (final m in _matches!)
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                                leading: AppAvatar(name: m.name, seed: m.userId, size: 40),
                                title: Text(m.name, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                                trailing: memberIds.contains(m.userId)
                                    ? Text('Sudah di grup', style: AppText.caption.copyWith(color: c.done))
                                    : _pending.contains(m.userId)
                                        ? Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(color: c.bgSubtle, borderRadius: BorderRadius.circular(AppRadius.full)),
                                            child: Text('Diundang', style: AppText.caption.copyWith(color: c.textSecondary)),
                                          )
                                        : FilledButton(
                                            style: smallBtn,
                                            onPressed: _inviting.contains(m.userId) ? null : () => _invite(m),
                                            child: const Text('Undang'),
                                          ),
                              ),
                          ],
                        ),
                ),
              const SizedBox(height: 16),
              Material(
                color: c.bgCard,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  onTap: () => shareInvite(g),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        IconTile(icon: Icons.send_rounded, size: 44, background: c.doneBg, foreground: c.done),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ajak lewat WhatsApp', style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                              Text('Untuk teman yang belum memakai aplikasi', style: AppText.caption.copyWith(color: c.textSecondary)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.textMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
