import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/ui.dart';
import '../../groups/presentation/group_widgets.dart';
import '../data/task_models.dart';

/// Kartu ringkasan tugas — komponen "Card/Tugas" di Figma.
class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.task, required this.onTap, this.showGroup = true, this.onDelete});

  final Task task;
  final VoidCallback onTap;
  final bool showGroup;

  /// Kalau diisi, kartu menampilkan tombol "Hapus" (hanya untuk pembuat / ketua).
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = task;
    final (gFg, gBg) = groupColors(t.groupColor, c);
    final late = t.deadline != null && !t.isDone && isOverdue(t.deadline!);
    return Material(
      color: c.bgCard,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (showGroup)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: gBg, borderRadius: BorderRadius.circular(AppRadius.full)),
                        child: Text(t.groupName, style: AppText.small.copyWith(color: gFg), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: 8),
                  StatusBadge(t.badge),
                ],
              ),
              const SizedBox(height: 12),
              Text(t.title, style: AppText.title.copyWith(color: c.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
              if (t.deadline != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.event_outlined, size: 16, color: late ? c.revision : c.textSecondary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        t.isDone ? 'Selesai · ${formatDate(t.completedAt ?? t.deadline!)}' : '${formatDateTime(t.deadline!)} · ${relativeDeadline(t.deadline!)}',
                        style: AppText.caption.copyWith(color: late ? c.revision : c.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              ProgressBar(value: t.progress, color: t.isDone ? c.done : c.primary),
              const SizedBox(height: 6),
              Text(t.progressLabel, style: AppText.caption.copyWith(color: c.textSecondary)),
              const SizedBox(height: 12),
              Row(
                children: [
                  AvatarStack(people: t.people),
                  const Spacer(),
                  Icon(Icons.chat_bubble_outline_rounded, size: 18, color: c.textSecondary),
                  const SizedBox(width: 4),
                  Text('${t.commentCount}', style: AppText.caption.copyWith(color: c.textSecondary)),
                ],
              ),
              if (onDelete != null) ...[
                const SizedBox(height: 8),
                Divider(color: c.border, height: 1),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: c.revision,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 36),
                    ),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text('Hapus', style: AppText.caption.copyWith(color: c.revision)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.color, this.height = 8});

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        backgroundColor: c.bgSubtle,
        color: color ?? c.primary,
      ),
    );
  }
}

/// Avatar bertumpuk (maks. 4 + sisa).
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.people, this.size = 30, this.ring});

  final List<(String id, String name)> people;
  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (people.isEmpty) return const SizedBox.shrink();
    final shown = people.take(4).toList();
    final extra = people.length - shown.length;
    final step = size * 0.7;
    final count = shown.length + (extra > 0 ? 1 : 0);
    return SizedBox(
      width: step * (count - 1) + size + 4,
      height: size + 4,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: AppAvatar(name: shown[i].$2, seed: shown[i].$1, size: size, ring: ring ?? c.bgCard),
            ),
          if (extra > 0)
            Positioned(
              left: shown.length * step,
              child: Container(
                width: size + 4,
                height: size + 4,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.bgSubtle, shape: BoxShape.circle, border: Border.all(color: ring ?? c.bgCard, width: 2)),
                child: Text('+$extra', style: AppText.small.copyWith(color: c.textSecondary)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cincin progres dengan persentase di tengah.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 56, this.color, this.track, this.textColor});

  final double value;
  final double size;
  final Color? color;
  final Color? track;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: size,
            child: CircularProgressIndicator(
              value: value.clamp(0, 1),
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: color ?? c.primary,
              backgroundColor: track ?? c.bgCard,
            ),
          ),
          Text('${(value * 100).round()}%', style: AppText.small.copyWith(color: textColor ?? color ?? c.primary)),
        ],
      ),
    );
  }
}
