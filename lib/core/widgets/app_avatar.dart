import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Warna avatar — sama dengan varian "Avatar" di Figma.
enum AvatarTone {
  purple,
  sky,
  peach,
  green;

  /// Warna tetap untuk satu orang, dipilih dari id/nama supaya konsisten di semua layar.
  static AvatarTone fromSeed(String seed) =>
      AvatarTone.values[seed.codeUnits.fold<int>(0, (a, b) => a + b) % AvatarTone.values.length];

  (Color fg, Color bg) colorsOf(AppColors c) => switch (this) {
        AvatarTone.purple => (c.primary, c.primarySoft),
        AvatarTone.sky => (c.sky, c.skyBg),
        AvatarTone.peach => (c.peach, c.peachBg),
        AvatarTone.green => (c.done, c.doneBg),
      };
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  final second = parts.length > 1 ? parts[1].characters.first : '';
  return (first + second).toUpperCase();
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.seed, this.size = 36, this.ring});

  final String name;

  /// Dipakai untuk memilih warna; biasanya id pengguna. Default: nama.
  final String? seed;
  final double size;

  /// Warna cincin luar (misalnya putih saat avatar ditumpuk).
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = AvatarTone.fromSeed(seed ?? name).colorsOf(context.colors);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring!, width: 2),
      ),
      child: Text(
        initialsOf(name),
        style: AppText.small.copyWith(color: fg, fontSize: size * 0.3),
      ),
    );
  }
}
