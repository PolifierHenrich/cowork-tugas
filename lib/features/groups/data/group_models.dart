/// Warna grup — disimpan di kolom groups.color.
enum GroupColor {
  blue,
  sky,
  peach,
  green,
  amber,
  red;

  static GroupColor parse(String? v) => GroupColor.values.firstWhere((c) => c.name == v, orElse: () => GroupColor.blue);
}

enum GroupRole {
  ketua,
  anggota;

  static GroupRole parse(String? v) => v == 'ketua' ? GroupRole.ketua : GroupRole.anggota;
}

class Group {
  const Group({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.color,
    this.description,
    this.memberCount = 0,
    this.myRole,
  });

  /// Dari query `group_members` yang menyertakan relasi `groups(...)`.
  factory Group.fromMembership(Map<String, dynamic> row) {
    final g = row['groups'] as Map<String, dynamic>;
    return Group.fromMap(g, myRole: GroupRole.parse(row['role'] as String?));
  }

  factory Group.fromMap(Map<String, dynamic> g, {GroupRole? myRole}) {
    final counts = g['group_members'];
    final count = counts is List && counts.isNotEmpty ? (counts.first['count'] as num).toInt() : 0;
    return Group(
      id: g['id'] as String,
      name: g['name'] as String,
      description: g['description'] as String?,
      inviteCode: (g['invite_code'] as String?) ?? '',
      color: GroupColor.parse(g['color'] as String?),
      memberCount: count,
      myRole: myRole,
    );
  }

  final String id;
  final String name;
  final String? description;
  final String inviteCode;
  final GroupColor color;
  final int memberCount;
  final GroupRole? myRole;

  bool get iAmLeader => myRole == GroupRole.ketua;

  /// Kode ditampilkan berkelompok supaya mudah dibaca: BD3X-7K2A.
  String get prettyCode => inviteCode.length == 8 ? '${inviteCode.substring(0, 4)}-${inviteCode.substring(4)}' : inviteCode;

  /// Link undangan; juga isi dari kode QR.
  String get inviteLink => 'coworktugas://app/join/$inviteCode';
}

class GroupMember {
  const GroupMember({required this.userId, required this.name, required this.role});

  factory GroupMember.fromMap(Map<String, dynamic> row) {
    final u = row['users'] as Map<String, dynamic>?;
    return GroupMember(
      userId: row['user_id'] as String,
      name: (u?['name'] as String?) ?? 'Pengguna',
      role: GroupRole.parse(row['role'] as String?),
    );
  }

  final String userId;
  final String name;
  final GroupRole role;
}

class GroupInvite {
  const GroupInvite({required this.id, required this.groupId, required this.groupName, required this.groupColor, this.inviterName});

  factory GroupInvite.fromMap(Map<String, dynamic> row) {
    final g = row['groups'] as Map<String, dynamic>?;
    final inviter = row['inviter'] as Map<String, dynamic>?;
    return GroupInvite(
      id: row['id'] as String,
      groupId: row['group_id'] as String,
      groupName: (g?['name'] as String?) ?? 'Grup',
      groupColor: GroupColor.parse(g?['color'] as String?),
      inviterName: inviter?['name'] as String?,
    );
  }

  final String id;
  final String groupId;
  final String groupName;
  final GroupColor groupColor;
  final String? inviterName;
}

/// Ambil kode undangan dari hasil scan QR / link / ketikan manual.
/// Menerima "coworktugas://app/join/BD3X7K2A", "BD3X-7K2A", atau "bd3x7k2a".
String? parseInviteCode(String raw) {
  var v = raw.trim();
  final i = v.lastIndexOf('/join/');
  if (i >= 0) v = v.substring(i + 6);
  v = v.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
  return v.length == 8 ? v : null;
}
