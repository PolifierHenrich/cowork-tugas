import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/ui.dart';
import '../data/task_models.dart';
import 'task_card.dart';

/// Kartu biru "Deadline terdekat" di Beranda (layar "02 · Beranda" di Figma).
class DeadlineHighlight extends StatelessWidget {
  const DeadlineHighlight({super.key, required this.task, required this.onTap});

  final Task task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = task;
    final white = c.onPrimary;
    return Material(
      color: c.primary,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              right: -50,
              top: -60,
              child: Container(width: 180, height: 180, decoration: BoxDecoration(shape: BoxShape.circle, color: white.withValues(alpha: 0.08))),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('DEADLINE TERDEKAT', style: AppText.small.copyWith(color: white.withValues(alpha: 0.75))),
                            const SizedBox(height: 6),
                            Text(t.title, style: AppText.h2.copyWith(color: white), maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(t.groupName, style: AppText.caption.copyWith(color: white.withValues(alpha: 0.85))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ProgressRing(value: t.progress, size: 64, color: white, track: white.withValues(alpha: 0.25), textColor: white),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      AvatarStack(people: t.people, ring: c.primary),
                      const Spacer(),
                      if (t.deadline != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(color: c.bgCard, borderRadius: BorderRadius.circular(AppRadius.full)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule_rounded, size: 16, color: c.primary),
                              const SizedBox(width: 6),
                              Text(relativeDeadline(t.deadline!), style: AppText.caption.copyWith(color: c.primary)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
