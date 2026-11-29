import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/failure_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:founder_os/presentation/today/today_notifier.dart';

/// Ufkun ekrandaki adı.
String goalHorizonLabel(AppLocalizations l, GoalHorizon h) => switch (h) {
  GoalHorizon.day => l.goalHorizonDay,
  GoalHorizon.week => l.goalHorizonWeek,
  GoalHorizon.month => l.goalHorizonMonth,
  GoalHorizon.quarter => l.goalHorizonQuarter,
  GoalHorizon.unknown => '',
};

/// "Hedef ekle" alt sayfası. Başarıda kapanır; hata (409 ve 400'de köprünün
/// iletisi) alanın altında görünür.
Future<void> showGoalAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppColors.of(context).scrim,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: const GoalAddSheet(),
    ),
  );
}

class GoalAddSheet extends ConsumerStatefulWidget {
  const GoalAddSheet({super.key});

  @override
  ConsumerState<GoalAddSheet> createState() => _GoalAddSheetState();
}

class _GoalAddSheetState extends ConsumerState<GoalAddSheet> {
  final _title = TextEditingController();
  GoalHorizon _horizon = GoalHorizon.week;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _canSubmit => !_busy && _title.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final l = AppLocalizations.of(context);
    final notifier = ref.read(todayProvider.notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await notifier.addGoal(_title.text.trim(), _horizon);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = actionFailureText(l, failure, 'goal add');
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.inner,
        AppSpacing.screen,
        AppSpacing.l,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.line,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: const SizedBox(width: 36, height: AppSpacing.xs),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          Semantics(
            header: true,
            child: Text(
              l.goalsAdd,
              style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          _FieldLabel(l.goalAddField),
          Semantics(
            label: l.goalAddField,
            child: TextField(
              key: const ValueKey('goal-add-title'),
              controller: _title,
              autofocus: true,
              enabled: !_busy,
              maxLength: goalTitleMax,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _submit(),
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(AppSpacing.fieldPadding),
                counterText: '',
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.inner),
          _FieldLabel(l.goalAddHorizon),
          _HorizonPicker(
            value: _horizon,
            onChanged: _busy ? null : (h) => setState(() => _horizon = h),
          ),
          const SizedBox(height: AppSpacing.l),
          PrimaryButton(
            key: const ValueKey('goal-add-submit'),
            label: l.goalAddSubmit,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Dört ufuk, iki satırda ikişer seçenek.
class _HorizonPicker extends StatelessWidget {
  const _HorizonPicker({required this.value, required this.onChanged});

  final GoalHorizon value;
  final ValueChanged<GoalHorizon>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget option(GoalHorizon h) => Expanded(
      child: _HorizonOption(
        key: ValueKey('goal-horizon-${h.name}'),
        label: goalHorizonLabel(l, h),
        selected: h == value,
        onTap: onChanged == null ? null : () => onChanged!(h),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            option(GoalHorizon.day),
            const SizedBox(width: AppSpacing.s),
            option(GoalHorizon.week),
          ],
        ),
        const SizedBox(height: AppSpacing.s),
        Row(
          children: [
            option(GoalHorizon.month),
            const SizedBox(width: AppSpacing.s),
            option(GoalHorizon.quarter),
          ],
        ),
      ],
    );
  }
}

class _HorizonOption extends StatelessWidget {
  const _HorizonOption({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.field);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? c.statusResearchBg : c.bgField,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? c.accent : c.bgField, width: 1.5),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.label.copyWith(
                    color: selected ? c.accent : c.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s),
      child: ExcludeSemantics(
        child: Text(
          text,
          style: AppTextStyles.label.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ),
    );
  }
}
