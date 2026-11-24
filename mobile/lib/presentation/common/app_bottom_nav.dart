import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Yüzen alt gezinme: Bugün, Fikirler, yakalama düğmesi, Projeler, Ayarlar.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    required this.currentIndex,
    required this.onSelect,
    required this.onCapture,
    super.key,
  });

  /// Sekme sırası: 0 Bugün, 1 Fikirler, 2 Projeler, 3 Ayarlar.
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onCapture;

  /// Gezinmenin altında içerik kalmasın diye ekranların alt boşluğu.
  static double contentInset(BuildContext context) =>
      AppSpacing.navHeight +
      AppSpacing.navBottom +
      AppSpacing.m +
      MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    Widget tab(int index, IconData icon, String label) => Expanded(
      child: _NavItem(
        icon: icon,
        label: label,
        selected: index == currentIndex,
        onTap: () => onSelect(index),
      ),
    );
    return Container(
      height: AppSpacing.navHeight,
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.nav),
        boxShadow: AppShadows.focusCard,
      ),
      child: Row(
        children: [
          tab(0, LucideIcons.sun, l.navToday),
          tab(1, LucideIcons.lightbulb, l.navIdeas),
          Expanded(
            child: Center(
              child: Tooltip(
                message: l.navCapture,
                child: Material(
                  color: c.accent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onCapture,
                    child: SizedBox.square(
                      dimension: AppSpacing.captureButton,
                      child: Icon(LucideIcons.plus, color: c.onAccent),
                    ),
                  ),
                ),
              ),
            ),
          ),
          tab(2, LucideIcons.folder, l.navProjects),
          tab(3, LucideIcons.sliders_horizontal, l.navSettings),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = selected ? c.accentStrong : c.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.nav),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.nav.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
