import '../../../core/utils/date_format.dart';
import '../../../core/widgets/status_badge.dart';
import '../../groups/data/group_models.dart';

enum PartStatus {
  belum,
  selesai,
  perluRevisi;

  static PartStatus parse(String? v) => switch (v) {
        'selesai' => PartStatus.selesai,
        'perlu_revisi' => PartStatus.perluRevisi,
        _ => PartStatus.belum,
      };

  TaskStatus get badge => switch (this) {
        PartStatus.belum => TaskStatus.belum,
        PartStatus.selesai => TaskStatus.selesai,
        PartStatus.perluRevisi => TaskStatus.revisi,
      };
}

DateTime? _date(dynamic v) => v == null ? null : DateTime.parse(v as String).toLocal();
String? _name(dynamic user) => user is Map ? user['name'] as String? : null;

class PartFeedback {
  const PartFeedback({required this.id, required this.isRevision, this.note, required this.userId, required this.userName, required this.createdAt});

  factory PartFeedback.fromMap(Map<String, dynamic> m) => PartFeedback(
        id: m['id'] as String,
        isRevision: m['type'] == 'revisi',
        note: m['note'] as String?,
        userId: m['user_id'] as String?,
        userName: _name(m['user']) ?? 'Anggota',
        createdAt: _date(m['created_at'])!,
      );

  final String id;
  final bool isRevision;
  final String? note;
  final String? userId;
  final String userName;
  final DateTime createdAt;
}

class TaskPart {
  const TaskPart({
    required this.id,
    required this.title,
    required this.position,
    required this.status,
    this.assigneeId,
    this.assigneeName,
    this.completedById,
    this.completedByName,
    this.completedAt,
    this.feedback = const [],
  });

  factory TaskPart.fromMap(Map<String, dynamic> m) {
    final fb = ((m['part_feedback'] as List?) ?? const [])
        .map((e) => PartFeedback.fromMap(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return TaskPart(
      id: m['id'] as String,
      title: m['title'] as String,
      position: (m['position'] as num?)?.toInt() ?? 0,
      status: PartStatus.parse(m['status'] as String?),
      assigneeId: m['assignee_id'] as String?,
      assigneeName: _name(m['assignee']),
      completedById: m['completed_by'] as String?,
      completedByName: _name(m['completer']),
      completedAt: _date(m['completed_at']),
      feedback: fb,
    );
  }

  final String id;
  final String title;
  final int position;
  final PartStatus status;
  final String? assigneeId;
  final String? assigneeName;
  final String? completedById;
  final String? completedByName;
  final DateTime? completedAt;
  final List<PartFeedback> feedback;

  bool get isDone => status == PartStatus.selesai;

  /// Catatan revisi terakhir (ditampilkan selama status masih "perlu revisi").
  PartFeedback? get latestRevision {
    for (final f in feedback.reversed) {
      if (f.isRevision) return f;
    }
    return null;
  }

  /// "Dina" atau "Dina · dikerjakan Andi" kalau yang menyelesaikan orang lain.
  String get whoLabel {
    final owner = assigneeName ?? 'Belum ada penanggung jawab';
    if (completedByName != null && completedById != assigneeId) return '$owner · dikerjakan $completedByName';
    return owner;
  }
}

class Task {
  const Task({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.groupColor,
    required this.title,
    this.description,
    this.deadline,
    required this.isDone,
    this.createdById,
    this.createdByName,
    this.completedAt,
    this.parts = const [],
    this.commentCount = 0,
  });

  factory Task.fromMap(Map<String, dynamic> m) {
    final g = m['groups'] as Map<String, dynamic>?;
    final parts = ((m['task_parts'] as List?) ?? const [])
        .map((e) => TaskPart.fromMap(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final counts = m['task_comments'];
    return Task(
      id: m['id'] as String,
      groupId: m['group_id'] as String,
      groupName: (g?['name'] as String?) ?? 'Grup',
      groupColor: GroupColor.parse(g?['color'] as String?),
      title: m['title'] as String,
      description: m['description'] as String?,
      deadline: _date(m['deadline']),
      isDone: m['status'] == 'selesai',
      createdById: m['created_by'] as String?,
      createdByName: _name(m['creator']),
      completedAt: _date(m['completed_at']),
      parts: parts,
      commentCount: counts is List && counts.isNotEmpty ? (counts.first['count'] as num).toInt() : 0,
    );
  }

  final String id;
  final String groupId;
  final String groupName;
  final GroupColor groupColor;
  final String title;
  final String? description;
  final DateTime? deadline;
  final bool isDone;
  final String? createdById;
  final String? createdByName;
  final DateTime? completedAt;
  final List<TaskPart> parts;
  final int commentCount;

  int get doneCount => parts.where((p) => p.isDone).length;
  int get revisionCount => parts.where((p) => p.status == PartStatus.perluRevisi).length;
  double get progress => isDone ? 1 : (parts.isEmpty ? 0 : doneCount / parts.length);

  /// Status ringkas untuk badge di kartu tugas.
  TaskStatus get badge {
    if (isDone) return TaskStatus.selesai;
    if (revisionCount > 0) return TaskStatus.revisi;
    if (deadline != null && (isOverdue(deadline!) || isDueSoon(deadline!))) return TaskStatus.segera;
    return TaskStatus.belum;
  }

  String get progressLabel {
    if (parts.isEmpty) return 'Belum ada bagian';
    final base = '$doneCount dari ${parts.length} bagian selesai';
    return revisionCount > 0 ? '$base · $revisionCount perlu revisi' : base;
  }

  /// Orang-orang yang terlibat (penanggung jawab bagian), tanpa duplikat.
  List<(String id, String name)> get people {
    final seen = <String>{};
    final out = <(String, String)>[];
    for (final p in parts) {
      if (p.assigneeId != null && seen.add(p.assigneeId!)) out.add((p.assigneeId!, p.assigneeName ?? '?'));
    }
    return out;
  }
}

class TaskComment {
  const TaskComment({required this.id, required this.content, this.userId, required this.userName, required this.createdAt});

  factory TaskComment.fromMap(Map<String, dynamic> m) => TaskComment(
        id: m['id'] as String,
        content: m['content'] as String,
        userId: m['user_id'] as String?,
        userName: _name(m['user']) ?? 'Anggota',
        createdAt: _date(m['created_at'])!,
      );

  final String id;
  final String content;
  final String? userId;
  final String userName;
  final DateTime createdAt;
}

/// Draf bagian saat membuat tugas.
class PartDraft {
  PartDraft({this.title = '', this.assigneeId});

  String title;
  String? assigneeId;

  Map<String, dynamic> toJson() => {'title': title.trim(), 'assignee_id': assigneeId};
}
