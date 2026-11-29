import 'package:cowork_tugas/core/utils/phone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizePhone', () {
    test('nomor lokal berawalan 0 diubah ke +62', () {
      expect(normalizePhone('081234567890'), '+6281234567890');
    });

    test('spasi, tanda hubung, dan kurung diabaikan', () {
      expect(normalizePhone('0812-3456 7890'), '+6281234567890');
      expect(normalizePhone('(0812) 3456-7890'), '+6281234567890');
    });

    test('nomor berawalan 62 atau 8 dilengkapi kode negara', () {
      expect(normalizePhone('6281234567890'), '+6281234567890');
      expect(normalizePhone('81234567890'), '+6281234567890');
    });

    test('nomor internasional dengan + dipertahankan', () {
      expect(normalizePhone('+6281234567890'), '+6281234567890');
      expect(normalizePhone('+60123456789'), '+60123456789');
    });

    test('nomor tidak valid menghasilkan null', () {
      expect(normalizePhone(''), isNull);
      expect(normalizePhone('abc'), isNull);
      expect(normalizePhone('0812'), isNull);
      expect(normalizePhone('+1234567890123456'), isNull);
    });
  });
}
