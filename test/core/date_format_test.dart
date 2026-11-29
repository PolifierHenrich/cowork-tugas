import 'package:cowork_tugas/core/utils/date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Senin, 30 Nov 2026 pukul 10:00 sebagai "sekarang".
  final now = DateTime(2026, 11, 30, 10);

  test('formatDate & formatDateTime dalam Bahasa Indonesia', () {
    expect(formatDate(DateTime(2026, 12, 4)), 'Jumat, 4 Des');
    expect(formatDateTime(DateTime(2026, 12, 4, 23, 59)), 'Jumat, 4 Des · 23:59');
    expect(formatDateLong(DateTime(2026, 12, 4)), 'Jumat, 4 Des 2026');
  });

  test('relativeDeadline', () {
    expect(relativeDeadline(DateTime(2026, 11, 30, 23, 59), now: now), 'Hari ini');
    expect(relativeDeadline(DateTime(2026, 12, 1, 8), now: now), 'Besok');
    expect(relativeDeadline(DateTime(2026, 12, 3, 8), now: now), '3 hari lagi');
    expect(relativeDeadline(DateTime(2026, 11, 30, 8), now: now), 'Lewat deadline');
    expect(relativeDeadline(DateTime(2026, 11, 28, 8), now: now), 'Terlambat 2 hari');
  });

  test('isDueSoon & isOverdue', () {
    expect(isDueSoon(DateTime(2026, 12, 3, 23), now: now), isTrue);
    expect(isDueSoon(DateTime(2026, 12, 4, 1), now: now), isFalse);
    expect(isOverdue(DateTime(2026, 11, 29), now: now), isTrue);
    expect(isDueSoon(DateTime(2026, 11, 29), now: now), isFalse);
  });

  test('timeAgo', () {
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'baru saja');
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), '5 menit lalu');
    expect(timeAgo(now.subtract(const Duration(hours: 2)), now: now), '2 jam lalu');
    expect(timeAgo(DateTime(2026, 11, 29, 20, 5), now: now), 'kemarin 20:05');
  });
}
