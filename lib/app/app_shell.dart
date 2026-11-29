import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/ui.dart';
import '../features/groups/data/groups_repository.dart';
import '../features/groups/presentation/group_widgets.dart';

/// Kerangka utama dengan navigasi bawah 4 tab + tombol "+" di tengah.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _openCreateMenu(BuildContext context) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.bgCard,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (sheetContext) {
        Widget item(IconData icon, String title, String sub, Color fg, Color bg, VoidCallback action) => ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              leading: IconTile(icon: icon, size: 44, foreground: fg, background: bg),
              title: Text(title, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
              subtitle: Text(sub, style: AppText.caption.copyWith(color: c.textSecondary)),
              onTap: () {
                Navigator.of(sheetContext).pop();
                action();
              },
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                item(Icons.group_add_outlined, 'Buat grup', 'Mulai grup baru untuk tugas kelompok', c.primary, c.primarySoft,
                    () => context.push('/groups/new')),
                item(Icons.qr_code_scanner_rounded, 'Gabung grup', 'Pakai kode undangan atau scan QR', c.sky, c.skyBg,
                    () => context.push('/groups/join')),
                item(Icons.add_task_rounded, 'Tugas baru', 'Buat tugas di salah satu grupmu', c.done, c.doneBg,
                    () => _pickGroupForTask(context)),
              ],
            ),
          ),
        );
      },
    );
  }

  /// "Tugas baru" dari tombol +: pilih grupnya dulu (langsung kalau hanya punya 1 grup).
  Future<void> _pickGroupForTask(BuildContext context) async {
    final c = context.colors;
    final groups = await ProviderScope.containerOf(context, listen: false).read(myGroupsProvider.future);
    if (!context.mounted) return;
    if (groups.isEmpty) {
      showMessage(context, 'Buat atau gabung grup dulu untuk membuat tugas');
      return;
    }
    if (groups.length == 1) {
      context.push('/groups/${groups.first.id}/tasks/new');
      return;
    }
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
              child: Text('Tugas untuk grup mana?', style: AppText.h2.copyWith(color: c.textPrimary)),
            ),
            for (final g in groups)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: GroupTile(name: g.name, color: g.color, size: 40),
                title: Text(g.name, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                onTap: () => Navigator.of(s).pop(g.id),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (picked != null && context.mounted) context.push('/groups/$picked/tasks/new');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: _BottomNav(
        index: shell.currentIndex,
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        onCreate: () => _openCreateMenu(context),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onTap, required this.onCreate});

  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onCreate;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.checklist_rounded, Icons.checklist_rounded, 'Tugas'),
    (Icons.call_outlined, Icons.call_rounded, 'Panggilan'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget item(int i) {
      final (icon, activeIcon, label) = _items[i];
      final on = i == index;
      final color = on ? c.primary : c.textMuted;
      return Expanded(
        child: InkResponse(
          onTap: () => onTap(i),
          radius: 32,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(on ? activeIcon : icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(label, style: AppText.small.copyWith(color: color)),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        boxShadow: const [BoxShadow(color: Color(0x14141826), blurRadius: 16, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Row(
            children: [
              const SizedBox(width: 8),
              item(0),
              item(1),
              Expanded(
                child: Center(
                  child: Material(
                    color: c.primary,
                    shape: const CircleBorder(),
                    elevation: 6,
                    shadowColor: c.primary.withValues(alpha: 0.5),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onCreate,
                      child: SizedBox.square(
                        dimension: 56,
                        child: Icon(Icons.add_rounded, color: c.onPrimary, size: 28, semanticLabel: 'Buat baru'),
                      ),
                    ),
                  ),
                ),
              ),
              item(2),
              item(3),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Layar sementara untuk tab yang fiturnya dibuat di fase berikutnya.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title, required this.icon, required this.message});

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.h1.copyWith(color: c.textPrimary)),
              const Spacer(),
              Center(child: IconTile(icon: icon, size: 88, radius: 28)),
              const SizedBox(height: 20),
              Center(child: Text('Segera hadir', style: AppText.h2.copyWith(color: c.textPrimary))),
              const SizedBox(height: 8),
              Center(
                child: Text(message, textAlign: TextAlign.center, style: AppText.body.copyWith(color: c.textSecondary)),
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
