import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/settings/pair_sheet.dart';
import 'package:founder_os/presentation/settings/settings_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// P5 · Ayarlar: köprü adresi, eşleştirme durumu ve bağlantı denemesi.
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
    final status = switch (state.link) {
      BridgeLink.notPaired => l.settingsStatusNotPaired,
      BridgeLink.paired => l.settingsStatusPaired,
      BridgeLink.connected => l.settingsStatusConnected,
      BridgeLink.unreachable => l.settingsStatusUnreachable,
      BridgeLink.unauthorized => l.settingsStatusUnauthorized,
    };
    final statusText = state.tried ? l.settingsStatusTried(status) : status;
    final statusColor = switch (state.link) {
      BridgeLink.connected => c.statusGoFg,
      BridgeLink.unreachable || BridgeLink.unauthorized => c.statusNoGoFg,
      _ => c.textPrimary,
    };
    final paired = state.link != BridgeLink.notPaired;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        MediaQuery.paddingOf(context).top + AppSpacing.m,
        AppSpacing.screen,
        AppBottomNav.contentInset(context),
      ),
      children: [
        Text(
          l.settingsTitle,
          style: AppTextStyles.titleXl.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.section),
        Text(
          l.settingsBridgeSection,
          style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.titleGap),
        TextField(
          key: const ValueKey('bridge-address'),
          controller: _address,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) {
            if (_addressInvalid) setState(() => _addressInvalid = false);
          },
          onSubmitted: (_) => _commitAddress(),
          style: AppTextStyles.body.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            labelText: l.settingsAddressLabel,
            hintText: l.settingsAddressHint,
            errorText: _addressInvalid ? l.settingsAddressInvalid : null,
          ),
        ),
        const SizedBox(height: AppSpacing.m),
        Semantics(
          container: true,
          label: '${l.settingsStatusLabel}: $statusText',
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.settingsStatusLabel,
                style: AppTextStyles.label.copyWith(color: c.textSecondary),
              ),
              const SizedBox(width: AppSpacing.m),
              Expanded(
                child: Text(
                  statusText,
                  style: AppTextStyles.body.copyWith(color: statusColor),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.l),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: l.settingsPair,
                onPressed: state.busy || _working ? null : _pair,
              ),
            ),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: PrimaryButton(
                label: l.settingsTest,
                onPressed: state.busy || _working ? null : _test,
              ),
            ),
          ],
        ),
        if (paired) ...[
          const SizedBox(height: AppSpacing.m),
          Center(
            child: TextButton(
              onPressed: () =>
                  ref.read(settingsControllerProvider.notifier).unpair(),
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppSpacing.minTouch,
                  AppSpacing.minTouch,
                ),
                foregroundColor: c.statusNoGoFg,
                textStyle: AppTextStyles.button,
              ),
              child: Text(l.settingsUnpair),
            ),
          ),
        ],
      ],
    );
  }
}
