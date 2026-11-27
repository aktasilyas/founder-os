import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Rolün avatarı: yuvarlak, rolün rengi üstünde `assets/office/avatar_<rol>.png`.
/// Mimar "M" (görseli yok), köprü "K", kullanıcı baş harfleri, bilinmeyen
/// ajan adının ilk harfi; görsel yüklenemezse de baş harfe düşer. Ekran
/// okuyucuda rolün adı okunur.
class AgentAvatar extends StatelessWidget {
  const AgentAvatar({
    required this.agent,
    required this.size,
    this.dimmed = false,
    this.userInitials,
    super.key,
  });

  /// Olaydaki ajan adı (`arastirmaci`, `sef`, `gelistirici`, `inceleyici`,
  /// `kopru`, `kullanici` ya da bilinmeyen).
  final String agent;
  final double size;

  /// "Sırada" gösterimi: %50 saydam.
  final bool dimmed;

  /// Yalnız `kullanici` için; verilmezse "Sen" adının ilk harfi.
  final String? userInitials;

  static const _roles = {'arastirmaci', 'sef', 'gelistirici', 'inceleyici'};

  /// Mimarın görseli yok: "M" harfi `statusResearchBg` üstünde.
  static const _architect = 'mimar';

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final name = agentName(l, agent);
    final bg = _background(c);
    final fg = agent == userAgent || agent == _architect
        ? c.statusResearchFg
        : c.textSecondary;
    final initials = _initials(name);
    final fallback = Center(
      child: Text(
        initials,
        maxLines: 1,
        style: AppTextStyles.label.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: size * AppAvatar.initialRatio,
          height: 1,
        ),
      ),
    );
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final Widget content = _roles.contains(agent)
        ? ClipOval(
            child: Image.asset(
              'assets/office/avatar_$agent.png',
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * dpr).round(),
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => fallback,
            ),
          )
        : fallback;
    Widget circle = SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: content,
      ),
    );
    if (dimmed) {
      circle = Opacity(opacity: AppAvatar.dimmedOpacity, child: circle);
    }
    return Semantics(
      label: name,
      image: true,
      excludeSemantics: true,
      child: circle,
    );
  }

  Color _background(AppColors c) => switch (agent) {
    'arastirmaci' => c.statusPoolBg,
    'sef' => c.statusResearchBg,
    'gelistirici' => c.statusHoldBg,
    'inceleyici' => c.statusGoBg,
    'kullanici' || _architect => c.statusResearchBg,
    _ => c.bgField,
  };

  String _initials(String name) {
    final given = userInitials?.trim() ?? '';
    if (agent == userAgent && given.isNotEmpty) return given;
    if (name.isEmpty) return '?';
    return String.fromCharCode(name.runes.first).toUpperCase();
  }
}
