import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../data/auth_error.dart';
import '../data/auth_repository.dart';
import '../data/profile_repository.dart';

/// Layar "B3 · Profil" di Figma.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final profile = ref.watch(myProfileProvider);

    return Scaffold(
      body: SafeArea(
        child: switch (profile) {
          AsyncData(:final value) => _ProfileView(profile: value),
          AsyncError(:final error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(authErrorMessage(error), textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: () => ref.invalidate(myProfileProvider), child: const Text('Coba lagi')),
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

class _ProfileView extends ConsumerWidget {
  const _ProfileView({required this.profile});

  final UserProfile profile;

  Future<void> _editName(BuildContext context, WidgetRef ref) async {
    final c = context.colors;
    final controller = TextEditingController(text: profile.name);
    final newName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: c.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(sheet).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ubah nama', style: AppText.h2.copyWith(color: c.textPrimary)),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Nama',
              controller: controller,
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              onSubmitted: (v) => Navigator.of(sheet).pop(v.trim()),
            ),
            const SizedBox(height: 20),
            PrimaryButton(label: 'Simpan', onPressed: () => Navigator.of(sheet).pop(controller.text.trim())),
          ],
        ),
      ),
    );
    controller.dispose();
    if (newName == null || newName == profile.name) return;
    if (newName.length < 2) {
      if (context.mounted) showMessage(context, 'Nama minimal 2 karakter');
      return;
    }
    try {
      await ref.read(profileRepositoryProvider).updateName(newName);
      ref.invalidate(myProfileProvider);
      if (context.mounted) showMessage(context, 'Nama diperbarui');
    } catch (e) {
      if (context.mounted) showMessage(context, authErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    void soon() => showMessage(context, 'Segera hadir');

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        Row(
          children: [
            Expanded(child: Text('Profil', style: AppText.h1.copyWith(color: c.textPrimary))),
            CircleIconButton(icon: Icons.edit_outlined, tooltip: 'Ubah nama', onPressed: () => _editName(context, ref)),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            children: [
              AppAvatar(name: profile.name, seed: profile.id, size: 84),
              const SizedBox(height: 12),
              Text(profile.name, style: AppText.h2.copyWith(color: c.textPrimary), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(profile.email, style: AppText.caption.copyWith(color: c.textSecondary)),
              const SizedBox(height: 2),
              Text(profile.phone ?? 'Nomor HP belum terverifikasi', style: AppText.caption.copyWith(color: c.textSecondary)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            children: [
              _MenuItem(icon: Icons.notifications_none_rounded, label: 'Notifikasi', value: 'Aktif', onTap: soon),
              _MenuItem(icon: Icons.people_outline_rounded, label: 'Kontak tersinkron', onTap: soon),
              _MenuItem(icon: Icons.lock_outline_rounded, label: 'Privasi & keamanan', onTap: soon),
              _MenuItem(icon: Icons.palette_outlined, label: 'Tampilan', value: 'Terang', onTap: soon),
              _MenuItem(icon: Icons.help_outline_rounded, label: 'Bantuan & masukan', onTap: soon),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: c.revisionBg, foregroundColor: c.revision),
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
          child: const Text('Keluar'),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.icon, required this.label, this.value, required this.onTap});

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      leading: IconTile(icon: icon, size: 36, background: c.bgSubtle, foreground: c.textPrimary),
      title: Text(label, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null) Text(value!, style: AppText.caption.copyWith(color: c.textSecondary)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: c.textMuted),
        ],
      ),
    );
  }
}
