import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Token warna — sama persis dengan Variables "Tokens" di Figma (palet v3).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bgApp,
    required this.bgCard,
    required this.bgSubtle,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.onPrimary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.done,
    required this.doneBg,
    required this.revision,
    required this.revisionBg,
    required this.soon,
    required this.soonBg,
    required this.todo,
    required this.todoBg,
    required this.sky,
    required this.skyBg,
    required this.peach,
    required this.peachBg,
    required this.dark,
    required this.dark2,
  });

  final Color bgApp, bgCard, bgSubtle;
  final Color primary, primaryPressed, primarySoft, onPrimary;
  final Color textPrimary, textSecondary, textMuted, border;
  final Color done, doneBg, revision, revisionBg, soon, soonBg, todo, todoBg;
  final Color sky, skyBg, peach, peachBg;
  final Color dark, dark2;

  static const light = AppColors(
    bgApp: Color(0xFFF5F6FA),
    bgCard: Color(0xFFFFFFFF),
    bgSubtle: Color(0xFFEEF0F6),
    primary: Color(0xFF4C6FFF),
    primaryPressed: Color(0xFF3A57D6),
    primarySoft: Color(0xFFECF0FF),
    onPrimary: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF141826),
    textSecondary: Color(0xFF5B6178),
    textMuted: Color(0xFF9399AD),
    border: Color(0xFFE3E6EF),
    done: Color(0xFF16A37B),
    doneBg: Color(0xFFE1F6EF),
    revision: Color(0xFFE5484D),
    revisionBg: Color(0xFFFDECEC),
    soon: Color(0xFFC77700),
    soonBg: Color(0xFFFFF3DC),
    todo: Color(0xFF5B6178),
    todoBg: Color(0xFFEEF0F5),
    sky: Color(0xFF14A3C7),
    skyBg: Color(0xFFE0F5FA),
    peach: Color(0xFFF2765A),
    peachBg: Color(0xFFFEEDE8),
    dark: Color(0xFF12162A),
    dark2: Color(0xFF1E2440),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => this;
}

/// Radius & jarak — sama dengan Variables "Radius" dan "Spacing" di Figma.
abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const full = 999.0;
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

/// Gaya teks — sama dengan Text Styles di Figma (font Plus Jakarta Sans).
abstract final class AppText {
  static TextStyle _f(double size, FontWeight w, double lh, [double ls = 0]) =>
      GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: w, height: lh / size, letterSpacing: ls);

  static final display = _f(28, FontWeight.w800, 36, -0.5);
  static final h1 = _f(22, FontWeight.w700, 30, -0.3);
  static final h2 = _f(18, FontWeight.w700, 26, -0.2);
  static final title = _f(16, FontWeight.w600, 22);
  static final body = _f(14, FontWeight.w400, 20);
  static final bodyMedium = _f(14, FontWeight.w500, 20);
  static final caption = _f(12, FontWeight.w500, 16);
  static final small = _f(11, FontWeight.w600, 14, 0.1);
}

extension AppThemeX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

abstract final class AppTheme {
  static ThemeData get light {
    const c = AppColors.light;
    final textTheme = TextTheme(
      displaySmall: AppText.display,
      headlineMedium: AppText.h1,
      headlineSmall: AppText.h2,
      titleLarge: AppText.h2,
      titleMedium: AppText.title,
      titleSmall: AppText.bodyMedium,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      bodySmall: AppText.caption,
      labelLarge: AppText.title,
      labelMedium: AppText.caption,
      labelSmall: AppText.small,
    ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.full));
    OutlineInputBorder field(Color color, [double w = 1.5]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.primary,
        primary: c.primary,
        onPrimary: c.onPrimary,
        error: c.revision,
        surface: c.bgCard,
        onSurface: c.textPrimary,
      ),
      scaffoldBackgroundColor: c.bgApp,
      textTheme: textTheme,
      extensions: const [AppColors.light],
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgApp,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: AppText.title.copyWith(color: c.textPrimary),
        foregroundColor: c.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgCard,
        hintStyle: AppText.body.copyWith(color: c.textMuted),
        prefixIconColor: c.textMuted,
        suffixIconColor: c.textMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: field(c.border),
        enabledBorder: field(c.border),
        focusedBorder: field(c.primary, 2),
        errorBorder: field(c.revision),
        focusedErrorBorder: field(c.revision, 2),
        errorStyle: AppText.caption.copyWith(color: c.revision),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.primary.withValues(alpha: 0.4),
          disabledForegroundColor: c.onPrimary,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: pill,
          textStyle: AppText.title,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: c.bgCard,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: c.border, width: 1.5),
          shape: pill,
          textStyle: AppText.title,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.primary, textStyle: AppText.bodyMedium),
      ),
      cardTheme: CardThemeData(
        color: c.bgCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: AppText.bodyMedium.copyWith(color: c.onPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: c.border, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.primary : c.bgCard),
      ),
    );
  }
}
