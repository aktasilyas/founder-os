import 'package:flutter/material.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

ThemeData buildAppTheme() {
  const c = AppColors.light;
  final textTheme = TextTheme(
    headlineMedium: AppTextStyles.titleXl,
    titleLarge: AppTextStyles.titleL,
    titleMedium: AppTextStyles.cardTitle,
    bodyLarge: AppTextStyles.body,
    bodyMedium: AppTextStyles.body,
    bodySmall: AppTextStyles.bodySmall,
    labelLarge: AppTextStyles.button,
    labelMedium: AppTextStyles.label,
    labelSmall: AppTextStyles.chip,
  ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: c.bgPage,
    colorScheme: ColorScheme.light(
      primary: c.accent,
      onPrimary: c.onAccent,
      surface: c.bgCard,
      onSurface: c.textPrimary,
      error: c.statusNoGoFg,
      outline: c.line,
    ),
    textTheme: textTheme,
    dividerColor: c.line,
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bgCard,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: c.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheetTop),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.bgField,
      hintStyle: AppTextStyles.body.copyWith(color: c.textMuted),
      contentPadding: const EdgeInsets.all(AppSpacing.m),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: BorderSide.none,
      ),
    ),
    extensions: const [AppColors.light],
  );
}
