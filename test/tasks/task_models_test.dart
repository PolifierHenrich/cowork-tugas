import 'package:cowork_tugas/core/widgets/status_badge.dart';
import 'package:cowork_tugas/features/tasks/data/task_models.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _part(String id, int pos, String status, {String? assignee, String? assigneeName, String? by, String? byName, List<Map<String, dynamic>> feedback = const []}) => {
      'id': id,
      'title': 'Bab $pos',
      'position': pos,
      'status': status,
      'assignee_id': assignee,
      'assignee': assigneeName == null ? null : {'id': assignee, 'name': assigneeName},
      'completed_by': by,
      'completer': byName == null ? null : {'id': by, 'name': byName},
      'completed_at': by == null ? null : '2026-11-30T03:00:00Z',
      'part_feedback': feedback,
    };

Map<String, dynamic> _task({String status = 'aktif', String? deadline, required List<Map<String, dynamic>> parts}) => {
      'id': 't1',
      'group_id': 'g1',
      'title': 'Laporan ERD',
      'description': null,
      'deadline': deadline,
      'status': status,
      'created_by': 'u1',
      'completed_at': null,
      'groups': {'name': 'Kelompok 3', 'color': 'peach'},
      'creator': {'id': 'u1', 'name': 'Rizki'},
      'task_parts': parts,
      'task_comments': [
        {'count': 5},
      ],
    };

void main() {
  test('progres, label, dan urutan bagian', () {
    final t = Task.fromMap(_task(parts: [
      _part('p2', 1, 'perlu_revisi', assignee: 'u2', assigneeName: 'Dina', by: 'u3', byName: 'Andi', feedback: [
        {'id': 'f1', 'type': 'revisi', 'note': 'Kardinalitas belum ada', 'created_at': '2026-11-30T04:00:00Z', 'user_id': 'u4', 'user': {'name': 'Sari'}},
      ]),
      _part('p1', 0, 'selesai', assignee: 'u1', assigneeName: 'Rizki', by: 'u1', byName: 'Rizki'),
      _part('p3', 2, 'belum', assignee: 'u3', assigneeName: 'Andi'),
    ]));

    expect(t.parts.map((p) => p.id), ['p1', 'p2', 'p3']);
    expect(t.doneCount, 1);
    expect(t.revisionCount, 1);
    expect(t.progress, closeTo(1 / 3, 0.001));
    expect(t.progressLabel, '1 dari 3 bagian selesai · 1 perlu revisi');
    expect(t.badge, TaskStatus.revisi);
    expect(t.commentCount, 5);
    expect(t.people.map((p) => p.$2), ['Rizki', 'Dina', 'Andi']);
  });

  test('label "dikerjakan" muncul kalau yang menyelesaikan bukan penanggung jawab', () {
    final t = Task.fromMap(_task(parts: [
      _part('p1', 0, 'selesai', assignee: 'u2', assigneeName: 'Dina', by: 'u3', byName: 'Andi'),
      _part('p2', 1, 'selesai', assignee: 'u1', assigneeName: 'Rizki', by: 'u1', byName: 'Rizki'),
    ]));
    expect(t.parts[0].whoLabel, 'Dina · dikerjakan Andi');
    expect(t.parts[1].whoLabel, 'Rizki');
  });

  test('catatan revisi terakhir diambil dari riwayat', () {
    final t = Task.fromMap(_task(parts: [
      _part('p1', 0, 'perlu_revisi', assignee: 'u2', assigneeName: 'Dina', feedback: [
        {'id': 'f2', 'type': 'revisi', 'note': 'Kedua', 'created_at': '2026-11-30T06:00:00Z', 'user_id': 'u4', 'user': {'name': 'Sari'}},
        {'id': 'f1', 'type': 'revisi', 'note': 'Pertama', 'created_at': '2026-11-30T04:00:00Z', 'user_id': 'u4', 'user': {'name': 'Sari'}},
        {'id': 'f3', 'type': 'oke', 'note': null, 'created_at': '2026-11-30T05:00:00Z', 'user_id': 'u1', 'user': {'name': 'Rizki'}},
      ]),
    ]));
    expect(t.parts.first.latestRevision?.note, 'Kedua');
  });

  test('tugas selesai: progres penuh dan badge Selesai', () {
    final t = Task.fromMap(_task(status: 'selesai', parts: [_part('p1', 0, 'belum')]));
    expect(t.isDone, isTrue);
    expect(t.progress, 1);
    expect(t.badge, TaskStatus.selesai);
  });

  test('PartDraft hanya mengirim judul yang sudah dirapikan', () {
    expect(PartDraft(title: '  Bab 1  ', assigneeId: 'u1').toJson(), {'title': 'Bab 1', 'assignee_id': 'u1'});
  });
}
