import 'package:flutter/material.dart';

// Figma `Renk` koleksiyonu (tek mod: Açık) -> alan adı eşlemesi.
// `zemin/tuval` yalnızca Figma tuvalidir; uygulamada yoktur.
//   zemin/sayfa              -> bgPage
//   zemin/kart               -> bgCard
//   zemin/alan               -> bgField
//   metin/ana                -> textPrimary
//   metin/ikincil            -> textSecondary
//   metin/soluk              -> textMuted
//   cizgi                    -> line
//   vurgu/ana                -> accent
//   vurgu/ana-koyu           -> accentStrong
//   vurgu/ters               -> onAccent
//   durum/arastirma-zemin    -> statusResearchBg
//   durum/arastirma-metin    -> statusResearchFg
//   durum/havuz-zemin        -> statusPoolBg
//   durum/havuz-metin        -> statusPoolFg
//   durum/go-zemin           -> statusGoBg
//   durum/go-metin           -> statusGoFg
//   durum/ret-zemin          -> statusNoGoBg
//   durum/ret-metin          -> statusNoGoFg
//   durum/bekleme-zemin      -> statusHoldBg
//   durum/bekleme-metin      -> statusHoldFg
// Figma'da değişken yok, A2/A4 ekranlarından örneklendi:
//   alt sayfa perdesi        -> scrim (metin/ana %45; sayfa F3F5FC -> 9397A7)

/// Uygulama renkleri. `AppColors.of(context)` ile okunur.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bgPage,
    required this.bgCard,
    required this.bgField,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.line,
    required this.accent,
    required this.accentStrong,
    required this.onAccent,
    required this.statusResearchBg,
    required this.statusResearchFg,
    required this.statusPoolBg,
    required this.statusPoolFg,
    required this.statusGoBg,
    required this.statusGoFg,
    required this.statusNoGoBg,
    required this.statusNoGoFg,
    required this.statusHoldBg,
    required this.statusHoldFg,
    required this.scrim,
  });

  final Color bgPage;
  final Color bgCard;
  final Color bgField;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color line;
  final Color accent;
  final Color accentStrong;
  final Color onAccent;
  final Color statusResearchBg;
  final Color statusResearchFg;
  final Color statusPoolBg;
  final Color statusPoolFg;
  final Color statusGoBg;
  final Color statusGoFg;
  final Color statusNoGoBg;
  final Color statusNoGoFg;
  final Color statusHoldBg;
  final Color statusHoldFg;

  /// Alt sayfa ve kural sayfası açıkken arkadaki içeriği karartan perde.
  final Color scrim;

  static const light = AppColors(
    bgPage: Color(0xFFF3F5FC),
    bgCard: Color(0xFFFFFFFF),
    bgField: Color(0xFFEEF1FA),
    textPrimary: Color(0xFF1E2340),
    textSecondary: Color(0xFF4F5576),
    textMuted: Color(0xFF666C8E),
    line: Color(0xFFE4E8F5),
    accent: Color(0xFF5868E0),
    accentStrong: Color(0xFF4F5FD0),
    onAccent: Color(0xFFFFFFFF),
    statusResearchBg: Color(0xFFE8E5FF),
    statusResearchFg: Color(0xFF5A4AD1),
    statusPoolBg: Color(0xFFDCF0FA),
    statusPoolFg: Color(0xFF1F6A90),
    statusGoBg: Color(0xFFDAF5EA),
    statusGoFg: Color(0xFF17714F),
    statusNoGoBg: Color(0xFFFDE6E2),
    statusNoGoFg: Color(0xFFA8443A),
    statusHoldBg: Color(0xFFFFF0D6),
    statusHoldFg: Color(0xFF8A590B),
    scrim: Color(0x731E2340),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  @override
  AppColors copyWith({
    Color? bgPage,
    Color? bgCard,
    Color? bgField,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? line,
    Color? accent,
    Color? accentStrong,
    Color? onAccent,
    Color? statusResearchBg,
    Color? statusResearchFg,
    Color? statusPoolBg,
    Color? statusPoolFg,
    Color? statusGoBg,
    Color? statusGoFg,
    Color? statusNoGoBg,
    Color? statusNoGoFg,
    Color? statusHoldBg,
    Color? statusHoldFg,
    Color? scrim,
  }) {
    return AppColors(
      bgPage: bgPage ?? this.bgPage,
      bgCard: bgCard ?? this.bgCard,
      bgField: bgField ?? this.bgField,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      line: line ?? this.line,
      accent: accent ?? this.accent,
      accentStrong: accentStrong ?? this.accentStrong,
      onAccent: onAccent ?? this.onAccent,
      statusResearchBg: statusResearchBg ?? this.statusResearchBg,
      statusResearchFg: statusResearchFg ?? this.statusResearchFg,
      statusPoolBg: statusPoolBg ?? this.statusPoolBg,
      statusPoolFg: statusPoolFg ?? this.statusPoolFg,
      statusGoBg: statusGoBg ?? this.statusGoBg,
      statusGoFg: statusGoFg ?? this.statusGoFg,
      statusNoGoBg: statusNoGoBg ?? this.statusNoGoBg,
      statusNoGoFg: statusNoGoFg ?? this.statusNoGoFg,
      statusHoldBg: statusHoldBg ?? this.statusHoldBg,
      statusHoldFg: statusHoldFg ?? this.statusHoldFg,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bgPage: Color.lerp(bgPage, other.bgPage, t)!,
      bgCard: Color.lerp(bgCard, other.bgCard, t)!,
      bgField: Color.lerp(bgField, other.bgField, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      line: Color.lerp(line, other.line, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentStrong: Color.lerp(accentStrong, other.accentStrong, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      statusResearchBg: Color.lerp(
        statusResearchBg,
        other.statusResearchBg,
        t,
      )!,
      statusResearchFg: Color.lerp(
        statusResearchFg,
        other.statusResearchFg,
        t,
      )!,
      statusPoolBg: Color.lerp(statusPoolBg, other.statusPoolBg, t)!,
      statusPoolFg: Color.lerp(statusPoolFg, other.statusPoolFg, t)!,
      statusGoBg: Color.lerp(statusGoBg, other.statusGoBg, t)!,
      statusGoFg: Color.lerp(statusGoFg, other.statusGoFg, t)!,
      statusNoGoBg: Color.lerp(statusNoGoBg, other.statusNoGoBg, t)!,
      statusNoGoFg: Color.lerp(statusNoGoFg, other.statusNoGoFg, t)!,
      statusHoldBg: Color.lerp(statusHoldBg, other.statusHoldBg, t)!,
      statusHoldFg: Color.lerp(statusHoldFg, other.statusHoldFg, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}
