import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/ideas/capture_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/widgets/counters_row.dart';
import 'package:founder_os/presentation/ideas/widgets/focus_card.dart';
import 'package:founder_os/presentation/ideas/widgets/idea_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// A1 · Fikirler. Hiç fikir yoksa C1 (ilk açılış) içeriği.
class IdeasScreen extends ConsumerWidget {
  const IdeasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(ideaListsProvider);
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    return switch (lists) {
      AsyncData(:final value) when value.isEmpty => const _FirstRun(),
      AsyncData(:final value) => _IdeasList(lists: value, now: now),
      AsyncError(:final error) => _Failure(error: error),
      _ => const SizedBox.shrink(),
    };
  }
}

void _openIdea(BuildContext context, Idea idea) =>
    context.push('/fikir/${idea.id}');

/// Kısa liste: sıralamadaki ilk bu kadar fikir (yalnız puanı pozitifse).
const shortlistSize = 3;

/// Havuz sırası ve kısa liste (ALPHA-A3 sözleşme 4). Özetler yokken
/// (yükleniyor ya da hata) depo sırası kalır ve etiket verilmez.
({List<Idea> pool, Map<String, int> shortlist}) rankPool(
  List<Idea> pool,
  Map<String, EvidenceSummary>? summaries,
) {
  if (summaries == null) return (pool: pool, shortlist: const {});
  final ranked = rankIdeas(pool, summaries);
  final shortlist = <String, int>{};
  for (final idea in ranked.take(shortlistSize)) {
    final score = summaries[idea.id]?.score ?? 0;
    if (score > 0) shortlist[idea.id] = score;
  }
  return (pool: ranked, shortlist: shortlist);
}

class _IdeasList extends ConsumerWidget {
  const _IdeasList({required this.lists, required this.now});

  final IdeaLists lists;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final summariesAsync = ref.watch(evidenceSummariesProvider);
    final summariesError = summariesAsync is AsyncError
        ? summariesAsync.error
        : null;
    final (:pool, :shortlist) = rankPool(
      lists.pool,
      summariesError == null ? summariesAsync.value : null,
    );
    final sectionStyle = AppTextStyles.cardTitle.copyWith(color: c.textPrimary);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        MediaQuery.paddingOf(context).top + AppSpacing.xs,
        AppSpacing.screen,
        AppBottomNav.contentInset(context),
      ),
      children: [
        // Ad M1'de hep boş: selam "Merhaba", avatar yok.
        Text(
          dayHeader(now),
          style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
        ),
        Text(
          l.greeting,
          style: AppTextStyles.titleXl.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.section),
        CountersRow(
          researching: lists.researching.length,
          pool: lists.pool.length,
          decided: lists.decided.length,
          onDecidedTap: () => context.push('/fikirler/karara-baglanan'),
        ),
        if (lists.researching.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          Text(l.researchingNow, style: sectionStyle),
          const SizedBox(height: AppSpacing.titleGap),
          for (final (i, idea) in lists.researching.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.inner),
            FocusCard(
              idea: idea,
              onTap: () => _openIdea(context, idea),
              onDecide: () => context.push('/fikir/${idea.id}/karar'),
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.section),
        Row(
          children: [
            Text(l.sectionPool, style: sectionStyle),
            const SizedBox(width: AppSpacing.s),
            StatusTag(
              label: lists.pool.length.toString(),
              tone: StatusTone.pool,
              small: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.titleGap),
        if (summariesError != null && pool.isNotEmpty) ...[
          LoadFailure(
            error: summariesError,
            code: 'evidence-summaries',
            onRefresh: () => ref.invalidate(evidenceSummariesProvider),
          ),
          const SizedBox(height: AppSpacing.s),
        ],
        if (pool.isEmpty)
          Text(
            l.emptyPool,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
        for (final (i, idea) in pool.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.m),
          IdeaCard(
            idea: idea,
            now: now,
            shortlistScore: shortlist[idea.id],
            onTap: () => _openIdea(context, idea),
          ),
        ],
      ],
    );
  }
}

/// C1 · İlk açılış: tek eylem yakalama sayfasını açar.
class _FirstRun extends StatelessWidget {
  const _FirstRun();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final steps = [
      (l.firstRunStepCapture, StatusTone.pool),
      (l.firstRunStepResearch, StatusTone.research),
      (l.firstRunStepDecide, StatusTone.go),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.emptyInset,
        MediaQuery.paddingOf(context).top + AppSpacing.emptyTop,
        AppSpacing.emptyInset,
        AppBottomNav.contentInset(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.statusResearchBg,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: SizedBox.square(
                dimension: AppSpacing.emptyIcon,
                child: Icon(
                  LucideIcons.lightbulb,
                  size: 32,
                  color: c.statusResearchFg,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          Text(
            l.firstRunTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleXl.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            l.firstRunBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.section),
          Row(
            children: [
              for (final (i, (label, tone)) in steps.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.tileGap),
                Expanded(
                  child: ToneTile(
                    value: (i + 1).toString(),
                    label: label,
                    tone: tone,
                    centered: true,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          PrimaryButton(
            label: l.firstRunAction,
            onPressed: () => showCaptureSheet(context),
          ),
        ],
      ),
    );
  }
}

/// Yükleme hatası: tek satırlık uyarı ve yenileme eylemi.
class _Failure extends ConsumerWidget {
  const _Failure({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: LoadFailure(
          error: error,
          code: 'ideas-load',
          onRefresh: () => ref.invalidate(ideaListsProvider),
        ),
      ),
    );
  }
}
