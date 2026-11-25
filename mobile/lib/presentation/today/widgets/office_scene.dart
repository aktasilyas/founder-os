import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/office_state.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:founder_os/presentation/today/widgets/office_layout.dart';

/// D1 ofis sahnesi: boş oda ve dört masada rolün pozu, `OfficeLayout`
/// kesirleriyle. Genişlik verilen alanın tamamı (W), yükseklik W × 0,817;
/// taşan kırpılır. Balon çalışan (yoksa bekleyen) karakterin başının
/// üstündedir. Eksik görsel ya da bilinmeyen rol yeri boş bırakır.
class OfficeScene extends StatelessWidget {
  const OfficeScene({required this.state, required this.bubbleText, super.key});

  final OfficeState state;

  /// Balonun metni; null ya da balonlu masa yoksa balon çizilmez.
  final String? bubbleText;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = w * OfficeLayout.sceneAspect;
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final desks = {for (final d in state.desks) d.role: d};
          final slots = [...OfficeLayout.slots]
            ..sort((a, b) => a.y.compareTo(b.y));
          final roomRect = Rect.fromLTWH(
            OfficeLayout.roomLeft * w,
            OfficeLayout.roomTop * w,
            OfficeLayout.roomWidth * w,
            OfficeLayout.roomWidth * w * OfficeLayout.roomAspect,
          );
          final bubble = _bubbleAnchor(w);
          return SizedBox(
            width: w,
            height: h,
            child: ClipRect(
              child: ColoredBox(
                color: c.bgPage,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned.fromRect(
                      key: const ValueKey('office-room'),
                      rect: roomRect,
                      child: _asset(OfficeLayout.room, roomRect.width, dpr),
                    ),
                    for (final slot in slots)
                      if (desks[slot.role] case final desk?)
                        Positioned.fromRect(
                          key: ValueKey('office-slot-${slot.role}'),
                          rect: OfficeLayout.characterRect(slot, w),
                          child: _Bob(
                            enabled: desk.pose == Pose.working,
                            contentKey: ValueKey('office-bob-${slot.role}'),
                            child: AnimatedSwitcher(
                              duration: AppMotion.of(context),
                              switchInCurve: AppMotion.curve,
                              switchOutCurve: AppMotion.curve,
                              child: KeyedSubtree(
                                key: ValueKey(desk.pose),
                                child: _asset(
                                  OfficeLayout.poseAsset(slot.role, desk.pose),
                                  OfficeLayout.characterWidth * w,
                                  dpr,
                                ),
                              ),
                            ),
                          ),
                        ),
                    if (bubble != null && bubbleText != null)
                      Positioned.fill(
                        child: CustomSingleChildLayout(
                          delegate: _BubbleLayout(
                            anchor: bubble,
                            maxWidth: OfficeLayout.bubbleMaxWidth * w,
                          ),
                          child: _Bubble(text: bubbleText!),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Balonun dayandığı baş: çalışan masa, yoksa kararını bekleyen masa.
  Offset? _bubbleAnchor(double w) {
    DeskState? pick;
    for (final d in state.desks) {
      if (d.pose == Pose.working) {
        pick = d;
        break;
      }
    }
    pick ??= state.desks.where((d) => d.waitingBubble).firstOrNull;
    if (pick == null) return null;
    for (final slot in OfficeLayout.slots) {
      if (slot.role == pick.role) {
        return OfficeLayout.headAnchor(OfficeLayout.characterRect(slot, w));
      }
    }
    return null;
  }

  Widget _asset(String path, double width, double dpr) => Image.asset(
    path,
    width: width,
    fit: BoxFit.fitWidth,
    alignment: Alignment.topCenter,
    cacheWidth: (width * dpr).round(),
    excludeFromSemantics: true,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}

/// Balonu başın üstünde ortalar, sahnenin içinde kalacak biçimde kaydırır.
class _BubbleLayout extends SingleChildLayoutDelegate {
  const _BubbleLayout({required this.anchor, required this.maxWidth});

  final Offset anchor;
  final double maxWidth;

  static const _inset = OfficeLayout.bubbleInset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(
          math.max(0, math.min(maxWidth, constraints.maxWidth - 2 * _inset)),
          math.max(0, constraints.maxHeight - 2 * _inset),
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size child) {
    final x = (anchor.dx - child.width / 2).clamp(
      _inset,
      math.max(_inset, size.width - _inset - child.width),
    );
    final y = (anchor.dy - child.height).clamp(
      _inset,
      math.max(_inset, size.height - _inset - child.height),
    );
    return Offset(x.toDouble(), y.toDouble());
  }

  @override
  bool shouldRelayout(_BubbleLayout old) =>
      old.anchor != anchor || old.maxWidth != maxWidth;
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      key: const ValueKey('office-bubble'),
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: OfficeLayout.bubblePaddingV,
          horizontal: OfficeLayout.bubblePaddingH,
        ),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.chip.copyWith(color: c.statusResearchFg),
        ),
      ),
    );
  }
}

/// Çalışan karakterin döngüsü (§15.7): 2 birim dikey, bir tur
/// `AppMotion.officeBob`. "Hareketi azalt" açıksa ya da karakter çalışmıyorsa
/// durur; sekme görünmezken `TickerMode` saati durdurur.
class _Bob extends StatefulWidget {
  const _Bob({
    required this.enabled,
    required this.contentKey,
    required this.child,
  });

  final bool enabled;
  final Key contentKey;
  final Widget child;

  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.officeBob,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Bob old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = widget.enabled && !MediaQuery.disableAnimationsOf(context);
    if (run) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating || _controller.value != 0) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = KeyedSubtree(key: widget.contentKey, child: widget.child);
    return AnimatedBuilder(
      animation: _controller,
      child: content,
      builder: (context, child) {
        // 0 → 1 → 0 yumuşak bir tur: (1 - cos 2πt) / 2.
        final t = (1 - math.cos(2 * math.pi * _controller.value)) / 2;
        return Transform.translate(
          offset: Offset(0, -AppMotion.officeBobDistance * t),
          child: child,
        );
      },
    );
  }
}
