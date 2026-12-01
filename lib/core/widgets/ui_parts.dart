import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Tombol ikon bulat (latar putih) — dipakai di top bar seperti di Figma.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = 44,
    this.background,
    this.foreground,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final Color? background;
  final Color? foreground;

  /// Titik kecil penanda (misalnya notifikasi baru).
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final button = Material(
      color: background ?? c.bgCard,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, size: size * 0.45, color: foreground ?? c.textPrimary),
        ),
      ),
    );
    return Tooltip(
      message: tooltip ?? '',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          if (showDot)
            Positioned(
              right: size * 0.2,
              top: size * 0.18,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: c.peach,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.bgCard, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kotak ikon berwarna lembut (tile) — dipakai di daftar menu & ilustrasi.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.size = 40, this.radius = 12, this.background, this.foreground});

  final IconData icon;
  final double size;
  final double radius;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background ?? c.primarySoft, borderRadius: BorderRadius.circular(radius)),
      child: Icon(icon, size: size * 0.5, color: foreground ?? c.primary),
    );
  }
}

/// Kartu putih bersudut besar — "card" di Figma.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.colors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: const [BoxShadow(color: Color(0x0F17172B), blurRadius: 16, offset: Offset(0, 4))],
      ),
      child: child,
    );
  }
}

/// Kolom input dengan label di atas — komponen "Input" di Figma.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
    this.suffix,
    this.textCapitalization = TextCapitalization.none,
    this.helper,
    this.maxLines = 1,
    this.minLines,
  });

  final int? maxLines;
  final int? minLines;

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;
  final TextCapitalization textCapitalization;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption.copyWith(color: c.textSecondary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          validator: validator,
          onFieldSubmitted: onSubmitted,
          textCapitalization: textCapitalization,
          maxLines: obscureText ? 1 : maxLines,
          minLines: minLines,
          style: AppText.body.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            helperText: helper,
            helperStyle: AppText.caption.copyWith(color: c.textMuted),
            prefixIcon: icon == null ? null : Icon(icon, size: 20),
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }
}

/// Tombol utama berbentuk pil dengan status loading.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
          : _ButtonContent(label: label, icon: icon),
    );
  }
}

/// Ikon + teks tombol; teks dipotong rapi (…) kalau tombolnya sempit.
class _ButtonContent extends StatelessWidget {
  const _ButtonContent({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

/// Tombol sekunder lembut (biru muda) — varian "Soft" di Figma.
class SoftButton extends StatelessWidget {
  const SoftButton({super.key, required this.label, required this.onPressed, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton(
      style: FilledButton.styleFrom(backgroundColor: c.primarySoft, foregroundColor: c.primary),
      onPressed: onPressed,
      child: _ButtonContent(label: label, icon: icon),
    );
  }
}

/// Top bar ala Figma: tombol kembali bulat + judul (+ subjudul) + aksi kanan.
class AppTopBar extends StatelessWidget {
  const AppTopBar({super.key, required this.title, this.subtitle, this.onBack, this.onTitleTap, this.actions = const [], this.centerTitle = false});

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;

  /// Ketuk judul (misalnya untuk membuka info grup / info kontak, seperti di WA).
  final VoidCallback? onTitleTap;
  final List<Widget> actions;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        if (onBack != null) ...[
          CircleIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Kembali', onPressed: onBack),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTitleTap,
            child: Column(
              crossAxisAlignment: centerTitle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.title.copyWith(color: c.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(subtitle!, style: AppText.caption.copyWith(color: c.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
        for (final a in actions) ...[const SizedBox(width: 8), a],
        if (centerTitle && onBack != null && actions.isEmpty) const SizedBox(width: 54),
      ],
    );
  }
}
