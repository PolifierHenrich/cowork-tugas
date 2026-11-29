import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_providers.dart';
import '../../auth/data/auth_repository.dart';
import 'task_models.dart';

const _taskSelect = 'id, group_id, title, description, deadline, status, created_by, completed_at, created_at, '
    'groups(name, color), '
    'creator:users!tasks_created_by_fkey(id, name), '
    'task_parts(id, title, position, assignee_id, status, completed_by, completed_at, '
    'assignee:users!task_parts_assignee_id_fkey(id, name), '
    'completer:users!task_parts_completed_by_fkey(id, name), '
    'part_feedback(id, type, note, created_at, user_id, user:users(id, name))), '
    'task_comments(count)';

/// Urutan tampil: yang aktif dulu (deadline terdekat di atas), lalu yang selesai.
List<Task> _sorted(List<Task> tasks) {
  final far = DateTime(9999);
  return tasks
    ..sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      return (a.deadline ?? far).compareTo(b.deadline ?? far);
    });
}

class TasksRepository {
  TasksRepository(this._client);

  final SupabaseClient _client;

  Future<List<Task>> groupTasks(String groupId) async {
    final rows = await _client.from('tasks').select(_taskSelect).eq('group_id', groupId);
    return _sorted(rows.map(Task.fromMap).toList());
  }

  /// Semua tugas dari semua grup yang diikuti (RLS otomatis membatasi).
  Future<List<Task>> myTasks() async {
    final rows = await _client.from('tasks').select(_taskSelect);
    return _sorted(rows.map(Task.fromMap).toList());
  }

  Future<Task> task(String id) async {
    final row = await _client.from('tasks').select(_taskSelect).eq('id', id).single();
    return Task.fromMap(row);
  }

  Future<List<TaskComment>> comments(String taskId) async {
    final rows = await _client
        .from('task_comments')
        .select('id, content, created_at, user_id, user:users(id, name)')
        .eq('task_id', taskId)
        .order('created_at');
    return rows.map(TaskComment.fromMap).toList();
  }

  Future<String> createTask({
    required String groupId,
    required String title,
    String? description,
    DateTime? deadline,
    required List<PartDraft> parts,
  }) async {
    final id = await _client.rpc('create_task', params: {
      'gid': groupId,
      'p_title': title,
      'p_description': description,
      'p_deadline': deadline?.toUtc().toIso8601String(),
      'p_parts': parts.where((p) => p.title.trim().isNotEmpty).map((p) => p.toJson()).toList(),
    });
    return id as String;
  }

  Future<void> completePart(String partId) => _client.rpc('complete_part', params: {'pid': partId});

  Future<void> reviewPart(String partId, {required bool approve, String? note}) =>
      _client.rpc('review_part', params: {'pid': partId, 'approve': approve, 'p_note': note});

  Future<void> setTaskDone(String taskId, bool done) => _client.rpc('set_task_done', params: {'tid': taskId, 'done': done});

  Future<void> addComment(String taskId, String content) {
    final uid = _client.auth.currentUser!.id;
    return _client.from('task_comments').insert({'task_id': taskId, 'user_id': uid, 'content': content.trim()});
  }

  Future<void> deleteTask(String taskId) => _client.from('tasks').delete().eq('id', taskId);

  /// Berlangganan perubahan sebuah tugas secara real-time (bagian, komentar, status).
  RealtimeChannel watchTask(String taskId, void Function() onChange) {
    PostgresChangeFilter byTask(String column) =>
        PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: column, value: taskId);
    return _client
        .channel('task-$taskId')
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'task_parts', filter: byTask('task_id'), callback: (_) => onChange())
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'task_comments', filter: byTask('task_id'), callback: (_) => onChange())
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'tasks', filter: byTask('id'), callback: (_) => onChange())
        .onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'part_feedback', callback: (_) => onChange())
        .subscribe();
  }

  Future<void> unwatch(RealtimeChannel channel) => _client.removeChannel(channel);
}

final tasksRepositoryProvider = Provider<TasksRepository>((ref) => TasksRepository(ref.watch(supabaseClientProvider)));

final groupTasksProvider = FutureProvider.autoDispose.family<List<Task>, String>((ref, groupId) {
  ref.watch(authStateProvider);
  return ref.watch(tasksRepositoryProvider).groupTasks(groupId);
});

final myTasksProvider = FutureProvider<List<Task>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(tasksRepositoryProvider).myTasks();
});

final taskProvider = FutureProvider.autoDispose.family<Task, String>((ref, id) {
  ref.watch(authStateProvider);
  return ref.watch(tasksRepositoryProvider).task(id);
});

final taskCommentsProvider = FutureProvider.autoDispose.family<List<TaskComment>, String>((ref, id) {
  ref.watch(authStateProvider);
  return ref.watch(tasksRepositoryProvider).comments(id);
});

/// Muat ulang data tugas di semua layar setelah ada perubahan.
void refreshTasks(WidgetRef ref, {String? taskId, String? groupId}) {
  ref.invalidate(myTasksProvider);
  if (groupId != null) ref.invalidate(groupTasksProvider(groupId));
  if (taskId != null) {
    ref.invalidate(taskProvider(taskId));
    ref.invalidate(taskCommentsProvider(taskId));
  }
}
