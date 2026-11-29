import 'package:share_plus/share_plus.dart';

import '../data/group_models.dart';

String inviteMessage(Group g) => 'Ayo gabung grup "${g.name}" di Cowork Tugas!\n\n'
    'Kode undangan: ${g.prettyCode}\n'
    'Buka aplikasi → tombol + → Gabung grup, lalu masukkan kodenya.\n\n'
    'Atau ketuk link ini kalau aplikasinya sudah terpasang: ${g.inviteLink}';

/// Membuka lembar "Bagikan" Android (WhatsApp, Telegram, dll.).
Future<void> shareInvite(Group g) =>
    SharePlus.instance.share(ShareParams(text: inviteMessage(g), subject: 'Undangan grup ${g.name}'));
