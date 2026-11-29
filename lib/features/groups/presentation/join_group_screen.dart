import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../data/group_models.dart';
import '../data/groups_repository.dart';
import 'group_widgets.dart';

/// Layar "C2 · Gabung grup" di Figma. Bisa dibuka dari link undangan
/// (`coworktugas://app/join/KODE`) sehingga kodenya terisi otomatis.
class JoinGroupScreen extends ConsumerStatefulWidget {
  const JoinGroupScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  ConsumerState<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends ConsumerState<JoinGroupScreen> {
  late final _code = TextEditingController(text: parseInviteCode(widget.initialCode ?? '') ?? '');
  bool _loading = false;
  String? _busyInvite;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final code = parseInviteCode(_code.text);
    if (code == null) {
      showMessage(context, 'Kode undangan terdiri dari 8 karakter');
      return;
    }
    setState(() => _loading = true);
    try {
      final id = await ref.read(groupsRepositoryProvider).joinByCode(code);
      refreshGroups(ref, id);
      if (!mounted) return;
      showMessage(context, 'Berhasil bergabung!');
      context.pushReplacement('/groups/$id');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message.contains('tidak ditemukan') ? 'Kode undangan tidak ditemukan' : authErrorMessage(e));
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _scan() async {
    final result = await context.push<String>('/groups/scan');
    if (result == null || !mounted) return;
    _code.text = result;
    await _join();
  }

  Future<void> _respond(GroupInvite invite, bool accept) async {
    setState(() => _busyInvite = invite.id);
    try {
      await ref.read(groupsRepositoryProvider).respondInvite(invite.id, accept: accept);
      refreshGroups(ref, invite.groupId);
      if (!mounted) return;
      if (accept) {
        context.pushReplacement('/groups/${invite.groupId}');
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
    final invites = ref.watch(myInvitesProvider).value ?? const <GroupInvite>[];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: AppTopBar(title: 'Gabung grup', onBack: () => context.pop()),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                children: [
                  Text('Masukkan kode undangan', style: AppText.h1.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 6),
                  Text('Minta kode 8 karakter dari ketua atau anggota grup.', style: AppText.body.copyWith(color: c.textSecondary)),
                  const SizedBox(height: 20),
                  CodeInput(controller: _code, length: 8, numeric: false, autofocus: widget.initialCode == null),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: Divider(color: c.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('atau', style: AppText.small.copyWith(color: c.textMuted)),
                      ),
                      Expanded(child: Divider(color: c.border)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Material(
                    color: c.bgCard,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      onTap: _loading ? null : _scan,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const IconTile(icon: Icons.qr_code_scanner_rounded, size: 48, radius: 14),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Scan kode QR', style: AppText.title.copyWith(color: c.textPrimary)),
                                  Text('Arahkan kamera ke QR grup temanmu', style: AppText.caption.copyWith(color: c.textSecondary)),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: c.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (invites.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text('Undangan untukmu', style: AppText.title.copyWith(color: c.textSecondary)),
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
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: PrimaryButton(label: 'Gabung', loading: _loading, onPressed: _join),
            ),
          ],
        ),
      ),
    );
  }
}
