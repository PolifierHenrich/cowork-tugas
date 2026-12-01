import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../data/task_models.dart';
import '../data/tasks_repository.dart';

/// Konfirmasi lalu hapus tugas. Mengembalikan `true` kalau berhasil dihapus.
Future<bool> confirmDeleteTask(BuildContext context, WidgetRef ref, Task t) async {
  final c = context.colors;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Hapus tugas?'),
      content: Text('"${t.title}" beserta semua bagian dan komentarnya akan dihapus permanen.'),
      actions: [
        TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.of(d).pop(true), child: Text('Hapus', style: TextStyle(color: c.revision))),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await ref.read(tasksRepositoryProvider).deleteTask(t.id);
    refreshTasks(ref, groupId: t.groupId);
    if (context.mounted) showMessage(context, 'Tugas dihapus');
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, authErrorMessage(e));
    return false;
  }
}
