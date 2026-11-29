import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Status bagian tugas — sama dengan komponen "Badge/Status" di Figma.
enum TaskStatus {
  selesai('Selesai'),
  revisi('Revisi'),
  segera('Segera'),
  belum('Belum');

  const TaskStatus(this.label);
  final String label;

  (Color fg, Color bg) colorsOf(AppColors c) => switch (this) {
        TaskStatus.selesai => (c.done, c.doneBg),
        TaskStatus.revisi => (c.revision, c.revisionBg),
        TaskStatus.segera => (c.soon, c.soonBg),
        TaskStatus.belum => (c.todo, c.todoBg),
      };
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = status.colorsOf(context.colors);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.full)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(status.label, style: AppText.small.copyWith(color: fg)),
        ],
      ),
    );
  }
}
