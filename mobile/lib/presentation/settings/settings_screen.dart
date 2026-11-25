import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/settings/pair_sheet.dart';
import 'package:founder_os/presentation/settings/settings_providers.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D9 · Ayarlar: bağlantı durumu kartı, köprü adresi, eşleştirme ve bağlantı
/// denemesi. "Eşleşmeyi kaldır" üç nokta menüsündedir.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _address = TextEditingController();
  bool _addressInvalid = false;
  bool _filled = false;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _fill(ref.read(settingsControllerProvider));
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _fill(SettingsState s) {
    if (_filled || !s.loaded) return;
    _filled = true;
    _address.text = s.address;
  }

  /// Alandaki adresi doğrular ve kaydeder; geçersizse alan altında hata.
  Future<bool> _commitAddress() async {
    final saved = await ref
        .read(settingsControllerProvider.notifier)
        .saveAddress(_address.text);
    if (!mounted) return false;
    setState(() => _addressInvalid = saved == null);
    if (saved != null) _address.text = saved;
    return saved != null;
  }

  Future<void> _pair() async {
    if (_working) return;
    setState(() => _working = true);
    try {
      if (!await _commitAddress() || !mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final l = AppLocalizations.of(context);
      final ok = await showPairSheet(context);
      if (ok == true) showNotice(messenger, l.pairedNotice);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _test() async {
    if (_working) return;
    setState(() => _working = true);
    try {
      if (!await _commitAddress()) return;
      await ref.read(settingsControllerProvider.notifier).check();
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsControllerProvider, (_, next) => _fill(next));
    final state = ref.watch(settingsControllerProvider);
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final paired = state.link != BridgeLink.notPaired;
    final busy = state.busy || _working;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        MediaQuery.paddingOf(context).top + AppSpacing.s,
        AppSpacing.screen,
        AppBottomNav.contentInset(context),
      ),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.settingsTitle,
                    style: AppTextStyles.titleXl.copyWith(color: c.textPrimary),
                  ),
                ),
              ),
              if (paired) _menu(context),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.inner),
        _LinkCard(
          key: const ValueKey('bridge-status'),
          state: state,
          now: ref.watch(clockProvider).now(),
        ),
        const SizedBox(height: AppSpacing.section),
        Semantics(
          header: true,
          child: Text(
            l.settingsBridgeSection,
            style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.titleGap),
        DetailCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Text(
                  l.settingsAddressLabel,
                  style: AppTextStyles.label.copyWith(color: c.textSecondary),
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              Semantics(
                label: l.settingsAddressLabel,
                child: TextField(
                  key: const ValueKey('bridge-address'),
                  controller: _address,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) {
                    if (_addressInvalid) {
                      setState(() => _addressInvalid = false);
                    }
                  },
                  onSubmitted: (_) => _commitAddress(),
                  style: AppTextStyles.body.copyWith(color: c.textPrimary),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.all(
                      AppSpacing.fieldPadding,
                    ),
                    hintText: l.settingsAddressHint,
                    errorText: _addressInvalid
                        ? l.settingsAddressInvalid
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.m),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.settingsPairingTitle,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          paired
                              ? l.settingsPairedLine
                              : l.settingsStatusNotPaired,
                          style: AppTextStyles.chip.copyWith(
                            color: c.textMuted,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (paired) ...[
                    const SizedBox(width: AppSpacing.s),
                    StatusTag(
                      label: l.settingsPairedTag,
                      tone: StatusTone.go,
                      small: true,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.m),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: paired ? l.settingsRepair : l.settingsPair,
                      onPressed: busy ? null : _pair,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.tileGap),
                  Expanded(
                    child: PrimaryButton(
                      label: l.settingsTest,
                      onPressed: busy ? null : _test,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.inner),
        Text(
          l.settingsPairNote,
          style: AppTextStyles.label.copyWith(
            color: c.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _menu(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return PopupMenuButton<int>(
      tooltip: l.settingsMenu,
      style: IconButton.styleFrom(
        minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
      ),
      icon: Icon(LucideIcons.ellipsis, color: c.textPrimary),
      color: c.bgCard,
      onSelected: (_) => ref.read(settingsControllerProvider.notifier).unpair(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 0,
          child: Text(
            l.settingsUnpair,
            style: AppTextStyles.body.copyWith(color: c.statusNoGoFg),
          ),
        ),
      ],
    );
  }
}

/// Bağlantı durumu kartı: zemin durumun renginde, nokta 12, başlık ve alt
/// yazı. Eşleşmiş ama henüz denenmemiş bağlantı araştırma tonundadır.
class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.state, required this.now, super.key});

  final SettingsState state;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final checkedAt = state.checkedAt;
    final (tone, title, subtitle) = switch (state.link) {
      BridgeLink.connected => (
        StatusTone.go,
        l.settingsStatusConnected,
        checkedAt == null
            ? l.settingsConnectedHint
            : l.teamDotPair(
                l.settingsConnectedHint,
                l.settingsTriedAgo(agoText(l, checkedAt, now)),
              ),
      ),
      BridgeLink.unreachable => (
        StatusTone.noGo,
        l.settingsStatusUnreachable,
        l.settingsUnreachableHint,
      ),
      BridgeLink.notPaired => (
        StatusTone.hold,
        l.settingsStatusNotPaired,
        l.settingsNotPairedHint,
      ),
      BridgeLink.unauthorized => (
        StatusTone.hold,
        l.settingsStatusUnauthorized,
        l.settingsUnauthorizedHint,
      ),
      BridgeLink.paired => (
        StatusTone.research,
        l.settingsStatusPaired,
        l.settingsPairedHint,
      ),
    };
    final (bg, fg) = toneColors(c, tone);
    final titleStyle = AppTextStyles.cardTitle.copyWith(color: fg);
    // Nokta başlığın ilk satırına ortalanır.
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(titleStyle.fontSize!) *
        titleStyle.height!;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.infoBox),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.listCardPadding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: lineHeight,
                child: Center(
                  child: SizedBox.square(
                    dimension: AppDot.link,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: titleStyle),
                    Text(
                      subtitle,
                      style: AppTextStyles.label.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
