import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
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

class _IdeasList extends StatelessWidget {
  const _IdeasList({required this.lists, required this.now});

  final IdeaLists lists;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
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
        if (lists.pool.isEmpty)
          Text(
            l.emptyPool,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
        for (final (i, idea) in lists.pool.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.m),
          IdeaCard(idea: idea, now: now, onTap: () => _openIdea(context, idea)),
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

/// Yükleme hatası: tek satırlık uyarı ve yenileme eylemi. Ayrıntı yalnızca
/// debug derlemesinde, hata başına bir kez yazılır (her yeniden çizimde değil).
class _Failure extends ConsumerStatefulWidget {
  const _Failure({required this.error});

  final Object error;

  @override
  ConsumerState<_Failure> createState() => _FailureState();
}

class _FailureState extends ConsumerState<_Failure> {
  @override
  void initState() {
    super.initState();
    _log();
  }

  @override
  void didUpdateWidget(_Failure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.error, widget.error)) _log();
  }

  void _log() {
    if (kDebugMode) debugPrint('IdeasScreen: ${widget.error}');
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l.unexpectedError('ideas-load'),
                style: AppTextStyles.body.copyWith(color: c.statusNoGoFg),
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            TextButton(
              onPressed: () => ref.invalidate(ideaListsProvider),
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppSpacing.minTouch,
                  AppSpacing.minTouch,
                ),
                foregroundColor: c.accentStrong,
                textStyle: AppTextStyles.button,
              ),
              child: Text(l.refresh),
            ),
          ],
        ),
      ),
    );
  }
}
