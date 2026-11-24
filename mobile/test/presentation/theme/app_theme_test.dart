import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

void main() {
  test('renkler TASARIM.md ile aynı', () {
    const c = AppColors.light;
    final expected = <String, (Color, Color)>{
      'bgPage': (c.bgPage, const Color(0xFFF3F5FC)),
      'bgCard': (c.bgCard, const Color(0xFFFFFFFF)),
      'bgField': (c.bgField, const Color(0xFFEEF1FA)),
      'textPrimary': (c.textPrimary, const Color(0xFF1E2340)),
      'textSecondary': (c.textSecondary, const Color(0xFF4F5576)),
      'textMuted': (c.textMuted, const Color(0xFF666C8E)),
      'line': (c.line, const Color(0xFFE4E8F5)),
      'accent': (c.accent, const Color(0xFF5868E0)),
      'accentStrong': (c.accentStrong, const Color(0xFF4F5FD0)),
      'onAccent': (c.onAccent, const Color(0xFFFFFFFF)),
      'statusResearchBg': (c.statusResearchBg, const Color(0xFFE8E5FF)),
      'statusResearchFg': (c.statusResearchFg, const Color(0xFF5A4AD1)),
      'statusPoolBg': (c.statusPoolBg, const Color(0xFFDCF0FA)),
      'statusPoolFg': (c.statusPoolFg, const Color(0xFF1F6A90)),
      'statusGoBg': (c.statusGoBg, const Color(0xFFDAF5EA)),
      'statusGoFg': (c.statusGoFg, const Color(0xFF17714F)),
      'statusNoGoBg': (c.statusNoGoBg, const Color(0xFFFDE6E2)),
      'statusNoGoFg': (c.statusNoGoFg, const Color(0xFFA8443A)),
      'statusHoldBg': (c.statusHoldBg, const Color(0xFFFFF0D6)),
      'statusHoldFg': (c.statusHoldFg, const Color(0xFF8A590B)),
    };
    expect(expected.length, 20);
    expected.forEach((name, pair) {
      expect(pair.$1, pair.$2, reason: name);
    });
  });

  test('alt sayfa perdesi metin/ana %45 (Figma A2 ve A4 örneklemesi)', () {
    const c = AppColors.light;
    expect(c.scrim, const Color(0x731E2340));
    expect(buildAppTheme().bottomSheetTheme.modalBarrierColor, c.scrim);
  });

  test('her yazı stili Plus Jakarta Sans ve bitişik harf kapalı', () {
    final styles = [
      AppTextStyles.titleXl,
      AppTextStyles.titleL,
      AppTextStyles.titleM,
      AppTextStyles.focusTitle,
      AppTextStyles.cardTitle,
      AppTextStyles.body,
      AppTextStyles.button,
      AppTextStyles.bodySmall,
      AppTextStyles.label,
      AppTextStyles.chip,
      AppTextStyles.nav,
    ];
    expect(styles.length, 11);
    for (final s in styles) {
      expect(s.fontFamily, 'PlusJakartaSans');
      expect(s.fontFeatures, contains(const FontFeature.disable('liga')));
    }
  });
}
