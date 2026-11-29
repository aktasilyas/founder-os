import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/failure_text.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:founder_os/presentation/today/goal_add_sheet.dart';
import 'package:founder_os/presentation/today/today_notifier.dart';

/// D1 "Hedefler" kartı: ufka göre gruplu etkin hedefler, her satırda
/// "Tamamlandı" (onay sorusu yok) ve altta "Hedef ekle". Başlık ekrandadır;
/// köprü desteklemiyorsa ekran bu kartı hiç çizmez.
class GoalsSection extends ConsumerStatefulWidget {
  const GoalsSection({required this.state, super.key});

  final GoalsState state;

  @override
  ConsumerState<GoalsSection> createState() => _GoalsSectionState();
}

class _GoalsSectionState extends ConsumerState<GoalsSection> {
  /// Arşivi süren hedef; o satırın eylemi pasif.
  String? _busyId;
  String? _error;

  Future<void> _archive(Goal goal) async {
    if (_busyId != null) return;
    final l = AppLocalizations.of(context);
    final notifier = ref.read(todayProvider.notifier);
    setState(() {
      _busyId = goal.id;
      _error = null;
    });
    final failure = await notifier.archiveGoal(goal.id);
    if (!mounted) return;
    setState(() {
      _busyId = null;
      _error = failure == null
          ? null
          : actionFailureText(l, failure, 'goal archive');
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final goals = widget.state.goals;
    final groups = goals == null
        ? const <(GoalHorizon, List<Goal>)>[]
        : groupGoals(goals);
    final loadError = widget.state.failure == null
        ? null
        : actionFailureText(l, widget.state.failure!, 'goals');
    final error = _error ?? loadError;
    return DetailCard(
      key: const ValueKey('goals-card'),
      radius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (goals != null && groups.isEmpty)
            Text(
              l.goalsEmpty,
              key: const ValueKey('goals-empty'),
              style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
            ),
          for (final (i, (horizon, items)) in groups.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.inner),
            Semantics(
              header: true,
              child: Text(
                goalHorizonLabel(l, horizon),
                key: ValueKey('goals-horizon-${horizon.name}'),
                style: AppTextStyles.label.copyWith(color: c.textSecondary),
              ),
            ),
            for (final g in items)
              _GoalRow(
                key: ValueKey('goal-${g.id}'),
                goal: g,
                onDone: _busyId == null ? () => _archive(g) : null,
              ),
          ],
          if (error != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              error,
              key: const ValueKey('goals-error'),
              style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.group),
          SecondaryButton(
            key: const ValueKey('goals-add'),
            label: l.goalsAdd,
            onPressed: () => showGoalAddSheet(context),
          ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal, required this.onDone, super.key});

  final Goal goal;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            goal.title,
            style: AppTextStyles.bodySmall.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        Semantics(
          button: true,
          enabled: onDone != null,
          label: l.goalDoneSemantics(goal.title),
          excludeSemantics: true,
          child: TextButton(
            key: ValueKey('goal-done-${goal.id}'),
            onPressed: onDone,
            style: TextButton.styleFrom(
              foregroundColor: c.accent,
              minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
              tapTargetSize: MaterialTapTargetSize.padded,
              textStyle: AppTextStyles.label,
            ),
            child: Text(l.goalDone),
          ),
        ),
      ],
    );
  }
}
