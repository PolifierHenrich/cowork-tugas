import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';

enum StickerTone { blue, sky, peach, green, amber, red }

class Sticker {
  const Sticker(this.key, this.emoji, this.label, this.tone);

  final String key;
  final String emoji;
  final String label;
  final StickerTone tone;
}

/// Paket stiker bawaan, bertema tugas kelompok. Pesan stiker hanya menyimpan `key`-nya.
const stickerPacks = <(String, List<Sticker>)>[
  (
    'Tugas',
    [
      Sticker('gas', '🔥', 'Gas!', StickerTone.peach),
      Sticker('semangat', '💪', 'Semangat!', StickerTone.blue),
      Sticker('siap', '🫡', 'Siap, ketua!', StickerTone.sky),
      Sticker('selesai', '✅', 'Udah beres!', StickerTone.green),
      Sticker('revisi', '😭', 'Revisi lagi…', StickerTone.red),
      Sticker('deadline', '⏰', 'Deadline!!', StickerTone.amber),
      Sticker('otw', '🏃', 'OTW ngerjain', StickerTone.sky),
      Sticker('begadang', '☕', 'Begadang dulu', StickerTone.peach),
      Sticker('call', '📞', 'Call yuk!', StickerTone.blue),
    ],
  ),
  (
    'Reaksi',
    [
      Sticker('makasih', '🙏', 'Makasih!', StickerTone.green),
      Sticker('mantap', '🤩', 'Mantap!', StickerTone.blue),
      Sticker('bingung', '🤔', 'Bingung…', StickerTone.amber),
      Sticker('wkwk', '😂', 'Wkwkwk', StickerTone.amber),
      Sticker('oke', '👌', 'Oke!', StickerTone.sky),
      Sticker('sabar', '🫠', 'Sabar…', StickerTone.peach),
      Sticker('love', '🥰', 'Love it', StickerTone.red),
      Sticker('keren', '😎', 'Keren!', StickerTone.blue),
      Sticker('tidur', '😴', 'Ngantuk…', StickerTone.sky),
    ],
  ),
];

Sticker? stickerByKey(String? key) {
  for (final (_, list) in stickerPacks) {
    for (final s in list) {
      if (s.key == key) return s;
    }
  }
  return null;
}

(Color fg, Color bg) _toneColors(StickerTone t, AppColors c) => switch (t) {
      StickerTone.blue => (c.primary, c.primarySoft),
      StickerTone.sky => (c.sky, c.skyBg),
      StickerTone.peach => (c.peach, c.peachBg),
      StickerTone.green => (c.done, c.doneBg),
      StickerTone.amber => (c.soon, c.soonBg),
      StickerTone.red => (c.revision, c.revisionBg),
    };

/// Tampilan satu stiker (dipakai di chat dan di pemilih stiker).
class StickerView extends StatelessWidget {
  const StickerView({super.key, required this.sticker, this.size = 132});

  final Sticker sticker;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _toneColors(sticker.tone, context.colors);
    return Semantics(
      label: 'Stiker ${sticker.label}',
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.08),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(size * 0.22),
          border: Border.all(color: fg.withValues(alpha: 0.25), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(sticker.emoji, style: TextStyle(fontSize: size * 0.38, height: 1.1)),
            SizedBox(height: size * 0.05),
            Text(
              sticker.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AppText.title.copyWith(color: fg, fontWeight: FontWeight.w800, fontSize: size * 0.12, height: 1.15),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lembar pemilih stiker. Mengembalikan `key` stiker yang dipilih.
Future<String?> pickSticker(BuildContext context) {
  final c = context.colors;
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: c.bgCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
    builder: (s) => DefaultTabController(
      length: stickerPacks.length,
      child: SizedBox(
        height: MediaQuery.of(s).size.height * 0.55,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Text('Stiker', style: AppText.h2.copyWith(color: c.textPrimary)),
                  const Spacer(),
                  Expanded(
                    flex: 2,
                    child: TabBar(
                      labelStyle: AppText.bodyMedium,
                      labelColor: c.primary,
                      unselectedLabelColor: c.textSecondary,
                      indicatorColor: c.primary,
                      dividerColor: Colors.transparent,
                      tabs: [for (final (name, _) in stickerPacks) Tab(text: name)],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final (_, list) in stickerPacks)
                    GridView.count(
                      crossAxisCount: 3,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      children: [
                        for (final st in list)
                          InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () => Navigator.of(s).pop(st.key),
                            child: FittedBox(child: StickerView(sticker: st)),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
