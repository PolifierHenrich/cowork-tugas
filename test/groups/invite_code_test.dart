import 'package:cowork_tugas/features/contacts/data/contacts_repository.dart';
import 'package:cowork_tugas/features/groups/data/group_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseInviteCode', () {
    test('menerima kode polos, huruf kecil, dan bertanda hubung', () {
      expect(parseInviteCode('BD3X7K2A'), 'BD3X7K2A');
      expect(parseInviteCode('bd3x-7k2a'), 'BD3X7K2A');
      expect(parseInviteCode('  BD3X 7K2A '), 'BD3X7K2A');
    });

    test('mengambil kode dari link / isi QR', () {
      expect(parseInviteCode('coworktugas://app/join/BD3X7K2A'), 'BD3X7K2A');
    });

    test('menolak kode yang panjangnya bukan 8', () {
      expect(parseInviteCode('BD3X7K'), isNull);
      expect(parseInviteCode('https://contoh.com'), isNull);
      expect(parseInviteCode(''), isNull);
    });
  });

  test('Group menampilkan kode berkelompok dan link undangan', () {
    const g = Group(id: '1', name: 'Kelompok 3', inviteCode: 'BD3X7K2A', color: GroupColor.blue);
    expect(g.prettyCode, 'BD3X-7K2A');
    expect(g.inviteLink, 'coworktugas://app/join/BD3X7K2A');
    expect(parseInviteCode(g.inviteLink), g.inviteCode);
  });

  test('phoneHash sama dengan hash di database (SHA-256 dari digit tanpa +)', () {
    expect(phoneHash('+6281200000001'), '4e003d1177f83dbcdaf43b5c76919905a3eb4ea891bba2f4815b09ab66a9e184');
  });
}
