/// Mengubah nomor HP yang diketik pengguna menjadi format internasional (E.164).
///
/// Contoh:
/// - `0812-3456-7890`   → `+6281234567890`
/// - `62 812 3456 7890` → `+6281234567890`
/// - `+6281234567890`   → `+6281234567890`
///
/// Mengembalikan `null` jika nomor tidak valid.
String? normalizePhone(String input) {
  final trimmed = input.trim();
  final hasPlus = trimmed.startsWith('+');
  var digits = trimmed.replaceAll(RegExp(r'\D'), '');

  if (digits.isEmpty) return null;

  if (!hasPlus) {
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (digits.startsWith('8')) {
      digits = '62$digits';
    }
  }

  // E.164: maksimal 15 digit. Nomor Indonesia minimal ±10 digit termasuk kode negara.
  if (digits.length < 10 || digits.length > 15) return null;

  return '+$digits';
}
