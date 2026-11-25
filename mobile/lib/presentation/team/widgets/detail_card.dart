import 'package:flutter/material.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

/// D3-D6 kartı: beyaz zemin, köşe 20 (karar kartı 24), kart gölgesi.
class DetailCard extends StatelessWidget {
  const DetailCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.listCardPadding),
    this.radius = AppRadius.infoBox,
    this.color,
    this.shadow = true,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Verilmezse `bgCard`.
  final Color? color;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final shape = BorderRadius.circular(radius);
    // Material: kart içindeki satırların dokunma izi kartın üstünde çizilir.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: shadow ? AppShadows.card : null,
      ),
      child: Material(
        color: color ?? c.bgCard,
        borderRadius: shape,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Kart içinde dokunulabilir satır: en az 48 yüksek, içerik dikeyde ortalı.
class TapRow extends StatelessWidget {
  const TapRow({required this.child, this.onTap, this.minHeight, super.key});

  final Widget child;
  final VoidCallback? onTap;

  /// Dokunulmayan satırın da en küçük yüksekliği; verilmezse yalnız
  /// dokunulabilir satır 48 olur.
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final onTap = this.onTap;
    final row = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: minHeight ?? (onTap == null ? 0 : AppSpacing.minTouch),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        heightFactor: 1,
        child: child,
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.field),
      child: row,
    );
  }
}
