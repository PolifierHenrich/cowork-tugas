import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../data/group_models.dart';

(Color fg, Color bg) groupColors(GroupColor color, AppColors c) => switch (color) {
      GroupColor.blue => (c.primary, c.primarySoft),
      GroupColor.sky => (c.sky, c.skyBg),
      GroupColor.peach => (c.peach, c.peachBg),
      GroupColor.green => (c.done, c.doneBg),
      GroupColor.amber => (c.soon, c.soonBg),
      GroupColor.red => (c.revision, c.revisionBg),
    };

/// Warna solid untuk pemilih warna grup.
Color groupSolid(GroupColor color, AppColors c) => groupColors(color, c).$1;

/// Kotak inisial grup (sudut membulat).
class GroupTile extends StatelessWidget {
  const GroupTile({super.key, required this.name, required this.color, this.size = 48});

  final String name;
  final GroupColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = groupColors(color, context.colors);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Text(
        initialsOf(name),
        style: (size >= 64 ? AppText.h1 : AppText.bodyMedium).copyWith(color: fg, fontSize: size * 0.32),
      ),
    );
  }
}

/// Baris grup di Beranda.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.group, required this.onTap});

  final Group group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bgCard,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              GroupTile(name: group.name, color: group.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group.name, style: AppText.bodyMedium.copyWith(color: c.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      [
                        '${group.memberCount} anggota',
                        if (group.description != null && group.description!.isNotEmpty) group.description!,
                      ].join(' · '),
                      style: AppText.caption.copyWith(color: c.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (group.iAmLeader) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(AppRadius.full)),
                  child: Text('Ketua', style: AppText.small.copyWith(color: c.primary)),
                ),
                const SizedBox(width: 6),
              ],
              Icon(Icons.chevron_right_rounded, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu undangan masuk dengan tombol Tolak / Terima.
class InviteCard extends StatelessWidget {
  const InviteCard({super.key, required this.invite, required this.onAccept, required this.onDecline, this.busy = false});

  final GroupInvite invite;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GroupTile(name: invite.groupName, color: invite.groupColor, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(invite.groupName, style: AppText.bodyMedium.copyWith(color: c.textPrimary)),
                    Text(
                      invite.inviterName == null ? 'Undangan grup' : 'Diundang oleh ${invite.inviterName}',
                      style: AppText.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: SoftButton(label: 'Tolak', onPressed: busy ? null : onDecline)),
              const SizedBox(width: 8),
              Expanded(child: PrimaryButton(label: 'Terima', loading: busy, onPressed: onAccept)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Baris "Media, tautan, dan dok" seperti di WA (isinya hadir bersama fitur file).
class MediaLinksRow extends StatelessWidget {
  const MediaLinksRow({super.key, this.count = 0, this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bgCard,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.perm_media_outlined, color: c.textSecondary),
              const SizedBox(width: 14),
              Expanded(child: Text('Media, tautan, dan dok', style: AppText.bodyMedium.copyWith(color: c.textPrimary))),
              Text('$count', style: AppText.body.copyWith(color: c.textSecondary)),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(child: Text(title, style: AppText.title.copyWith(color: c.textPrimary))),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!, style: AppText.caption.copyWith(color: c.primary))),
      ],
    );
  }
}
