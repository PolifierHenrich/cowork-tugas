// Format tanggal & waktu dalam Bahasa Indonesia, tanpa paket tambahan.

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String _two(int n) => n.toString().padLeft(2, '0');

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// "Jumat, 5 Des"
String formatDate(DateTime d) => '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// "Jumat, 5 Des 2026"
String formatDateLong(DateTime d) => '${formatDate(d)} ${d.year}';

/// "23:59"
String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// "Jumat, 5 Des · 23:59"
String formatDateTime(DateTime d) => '${formatDate(d)} · ${formatTime(d)}';

/// Sisa waktu ke deadline: "Hari ini", "Besok", "3 hari lagi", "Terlambat 2 hari".
String relativeDeadline(DateTime deadline, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final days = _dateOnly(deadline).difference(_dateOnly(n)).inDays;
  if (deadline.isBefore(n)) {
    return days >= 0 ? 'Lewat deadline' : 'Terlambat ${-days} hari';
  }
  if (days == 0) return 'Hari ini';
  if (days == 1) return 'Besok';
  return '$days hari lagi';
}

bool isOverdue(DateTime deadline, {DateTime? now}) => deadline.isBefore(now ?? DateTime.now());

/// Deadline dalam 3 hari ke depan (termasuk hari ini).
bool isDueSoon(DateTime deadline, {DateTime? now}) {
  final n = now ?? DateTime.now();
  return !deadline.isBefore(n) && _dateOnly(deadline).difference(_dateOnly(n)).inDays <= 3;
}

/// Waktu relatif untuk komentar & riwayat: "baru saja", "5 menit lalu", "kemarin".
String timeAgo(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = n.difference(t);
  if (diff.inMinutes < 1) return 'baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24 && _dateOnly(t) == _dateOnly(n)) return '${diff.inHours} jam lalu';
  if (_dateOnly(n).difference(_dateOnly(t)).inDays == 1) return 'kemarin ${formatTime(t)}';
  return formatDate(t);
}
