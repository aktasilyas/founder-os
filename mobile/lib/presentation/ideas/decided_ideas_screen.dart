import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

Verdict? _verdictOf(IdeaStatus s) => switch (s) {
  IdeaStatus.go => Verdict.go,
  IdeaStatus.noGo => Verdict.noGo,
  IdeaStatus.parked => Verdict.parked,
  IdeaStatus.pool || IdeaStatus.researching => null,
};

/// A10 · Karara bağlanan. Süzgeç (Tümü, Go, No-go, Park) ve karar kartları;
/// en yeni karar üstte.
class DecidedIdeasScreen extends ConsumerStatefulWidget {
  const DecidedIdeasScreen({super.key});

  @override
  ConsumerState<DecidedIdeasScreen> createState() => _DecidedIdeasScreenState();
}

class _DecidedIdeasScreenState extends ConsumerState<DecidedIdeasScreen> {
  /// `null`: Tümü.
  Verdict? _filter;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final lists = ref.watch(ideaListsProvider);
    final failure = lists is AsyncError<IdeaLists> ? lists.error : null;
    final decided = failure == null ? lists.value?.decided : null;
    final shown = [
      for (final idea in decided ?? const <Idea>[])
        if (_filter == null || _verdictOf(idea.status) == _filter) idea,
    ];
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.l + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          ScreenHeader(title: l.decidedTitle),
          const SizedBox(height: AppSpacing.inner),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                _FilterChip(
                  key: const ValueKey('filter-all'),
                  label: l.filterAll,
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                for (final v in Verdict.values) ...[
                  const SizedBox(width: AppSpacing.s),
                  _FilterChip(
                    key: ValueKey('filter-${v.name}'),
                    label: verdictLabel(l, v),
                    selected: _filter == v,
                    onTap: () => setState(() => _filter = v),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          if (failure != null)
            LoadFailure(
              error: failure,
              code: 'decided-load',
              onRefresh: () => ref.invalidate(ideaListsProvider),
            ),
          if (decided != null && shown.isEmpty)
            Text(
              l.emptyDecided,
              style: AppTextStyles.body.copyWith(color: c.textSecondary),
            ),
          for (final (i, idea) in shown.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.m),
            _DecidedCard(
              idea: idea,
              onTap: () => context.push('/fikir/${idea.id}'),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.pill);
    // Görünen hap kısa; dokunma alanı 48 birim (AGENTS §8.1).
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouch,
            minWidth: AppSpacing.minTouch,
          ),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? c.textPrimary : c.bgCard,
                borderRadius: radius,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.m,
                  vertical: AppSpacing.s,
                ),
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    color: selected ? c.onAccent : c.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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

class _DecidedCard extends ConsumerWidget {
  const _DecidedCard({required this.idea, required this.onTap});

  final Idea idea;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final verdict = _verdictOf(idea.status)!;
    final rationale = ref.watch(ideaDecisionProvider(idea.id)).value?.rationale;
    // Park'ta tarih etikette değil, altında ayrı satırda (A10).
    final revisitAt = verdict == Verdict.parked ? idea.revisitAt : null;
    final note = switch (verdict) {
      Verdict.go => l.queued,
      _ => null,
    };
    final label = verdictLabel(l, verdict);
    final radius = BorderRadius.circular(AppRadius.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: c.bgCard,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: StatusTag(
                          label: note == null
                              ? label
                              : l.tagWithNote(label, note),
                          tone: verdictTone(verdict),
                          small: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Text(
                      shortDate(idea.decidedAt!),
                      style: AppTextStyles.label.copyWith(
                        color: c.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                if (revisitAt != null) ...[
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    l.revisitLine(utcDate(revisitAt)),
                    style: AppTextStyles.label.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.inner),
                Text(
                  idea.title,
                  style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
                ),
                if (rationale != null && rationale.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    rationale,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
