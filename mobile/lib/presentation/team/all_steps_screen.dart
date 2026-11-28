import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// Bir aşamanın adımları (yeni → eski).
class _Group {
  _Group(this.stage);

  final TeamStage stage;
  final List<TeamEvent> events = [];
}

/// Aşamalar son olaylarına göre yeni → eski; her aşamada olaylar yeni → eski.
List<_Group> _groups(List<TeamEvent> events) {
  final byStage = <TeamStage, _Group>{};
  for (final e in events.reversed) {
    byStage.putIfAbsent(e.stage, () => _Group(e.stage)).events.add(e);
  }
  return byStage.values.toList();
}

/// Aşama etiketinin tonu: süren `research`, biten `go`, takılan `noGo`.
StatusTone _stageTone(TeamProject project, TeamStage stage) =>
    switch (lastJobOfStage(project, stage)?.status) {
      TeamJobStatus.done ||
      TeamJobStatus.approved ||
      TeamJobStatus.rejected ||
      TeamJobStatus.revised => StatusTone.go,
      TeamJobStatus.failed || TeamJobStatus.cancelled => StatusTone.noGo,
      null => StatusTone.neutral,
      _ => StatusTone.research,
    };

/// D10 · Tüm adımlar: aşama aşama bütün olaylar, yeni → eski. Liste tembeldir.
/// Kullanıcı en üstteyken yeni olay üstte görünür; aşağıdayken "Yeni olaylar
/// ↑" çipi çıkar, dokununca üste kayar.
class AllStepsScreen extends ConsumerStatefulWidget {
  const AllStepsScreen({required this.projectId, super.key});

  final String projectId;

  @override
  ConsumerState<AllStepsScreen> createState() => _AllStepsScreenState();
}

class _AllStepsScreenState extends ConsumerState<AllStepsScreen> {
  final _scroll = ScrollController();

  /// Kullanıcı en az bir kez kaydırdı mı. Açılışta gelen geçmiş olaylar çip
  /// çıkarmaz.
  bool _userScrolled = false;
  bool _newEvents = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool get _atTop {
    if (!_scroll.hasClients) return true;
    return _scroll.position.pixels <= AppSpacing.l;
  }

  void _onEventCount(int? previous, int next) {
    if (previous == null || next <= previous || !_userScrolled) return;
    if (_atTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
    } else {
      // Yeni satırlar okunan yerin üstüne eklenir: aradaki fark kadar
      // kaydırılır, okunan satır ekranda yerinde kalır.
      final oldMax = _scroll.hasClients
          ? _scroll.position.maxScrollExtent
          : 0.0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final p = _scroll.position;
        final delta = p.maxScrollExtent - oldMax;
        if (delta > 0) p.jumpTo(p.pixels + delta);
      });
      if (!_newEvents) setState(() => _newEvents = true);
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n is UserScrollNotification) _userScrolled = true;
    if (_newEvents && _atTop) setState(() => _newEvents = false);
    return false;
  }

  Future<void> _toTop() async {
    setState(() => _newEvents = false);
    if (!_scroll.hasClients) return;
    final duration = AppMotion.of(context);
    if (duration == Duration.zero) {
      _scroll.jumpTo(0);
    } else {
      await _scroll.animateTo(0, duration: duration, curve: AppMotion.curve);
    }
  }

  void _open(ProjectDocument doc) =>
      context.push('/proje/${widget.projectId}/belge', extra: doc);

  @override
  Widget build(BuildContext context) {
    final provider = projectDetailProvider(widget.projectId);
    ref.listen(provider.select((s) => s.events.length), _onEventCount);
    final s = ref.watch(provider);
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final project = s.project;
    final terminal = isTerminal(s);
    final top = MediaQuery.paddingOf(context).top + AppSpacing.xs;
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.l;

    return Scaffold(
      backgroundColor: c.bgPage,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              top,
              AppSpacing.screen,
              AppSpacing.s,
            ),
            child: ScreenHeader(title: l.allStepsTitle),
          ),
          if (s.connection == FeedConnection.reconnecting && !terminal)
            ReconnectingBanner(text: l.feedReconnecting),
          Expanded(
            child: Stack(
              children: [
                NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          AppSpacing.s,
                          AppSpacing.screen,
                          bottom,
                        ),
                        sliver: terminal || project == null
                            ? SliverToBoxAdapter(
                                child: ProjectStatusView(
                                  state: s,
                                  onReload: ref.read(provider.notifier).reload,
                                ),
                              )
                            : _steps(context, project, s.events),
                      ),
                    ],
                  ),
                ),
                if (_newEvents)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: AppSpacing.s,
                    child: Center(
                      child: PrimaryButton(
                        key: const ValueKey('feed-new-events'),
                        label: l.feedNewEvents,
                        onPressed: _toTop,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _steps(
    BuildContext context,
    TeamProject project,
    List<TeamEvent> events,
  ) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    if (events.isEmpty) {
      return SliverToBoxAdapter(
        child: Text(
          l.feedEmpty,
          style: AppTextStyles.body.copyWith(color: c.textSecondary),
        ),
      );
    }
    final current = currentActivity(project, events)?.globalId;
    final titles = featureTitles(project);
    final groups = _groups(events);
    return SliverMainAxisGroup(
      slivers: [
        for (var i = 0; i < groups.length; i++) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                top: i == 0 ? 0 : AppSpacing.group,
                bottom: AppSpacing.s,
              ),
              child: _StageHeading(
                stage: groups[i].stage,
                count: groups[i].events.length,
                tone: _stageTone(project, groups[i].stage),
              ),
            ),
          ),
          DecoratedSliver(
            decoration: BoxDecoration(
              color: c.bgCard,
              borderRadius: BorderRadius.circular(AppRadius.infoBox),
              boxShadow: AppShadows.card,
            ),
            sliver: SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.listCardPadding,
                vertical: AppSpacing.s,
              ),
              sliver: SliverList.builder(
                itemCount: groups[i].events.length,
                itemBuilder: (context, j) {
                  final e = groups[i].events[j];
                  final doc = opensDocument(e)
                      ? documentForEvent(l, project, e)
                      : null;
                  return StepRow(
                    key: ValueKey('step-${e.globalId}'),
                    event: e,
                    now: e.globalId == current,
                    featureTitles: titles,
                    onTap: doc == null ? null : () => _open(doc),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Aşama başlığı ve adım sayısı etiketi.
class _StageHeading extends StatelessWidget {
  const _StageHeading({
    required this.stage,
    required this.count,
    required this.tone,
  });

  final TeamStage stage;
  final int count;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Semantics(
      header: true,
      child: Row(
        children: [
          Flexible(
            child: Text(
              stageName(l, stage),
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          StatusTag(label: '$count', tone: tone, small: true),
        ],
      ),
    );
  }
}

/// D10 adım satırı: avatar 22, insan diliyle metin, sağda saat (koşan işin
/// son etkinliğinde "şimdi"). Reddedilen komut soluk; belgesi olan satır
/// dokununca D7'yi açar.
class StepRow extends StatelessWidget {
  const StepRow({
    required this.event,
    required this.now,
    this.onTap,
    this.featureTitles = const {},
    super.key,
  });

  final TeamEvent event;
  final bool now;
  final VoidCallback? onTap;

  /// Yol haritası maddelerinin adları (`featureTitles(project)`).
  final Map<int, String> featureTitles;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final e = event;
    final a = activityText(
      e,
      tense: now ? ActivityTense.present : ActivityTense.past,
      featureTitles: featureTitles,
    );
    final color = switch (e.type) {
      TeamEventType.error => c.statusNoGoFg,
      _ when a.muted => c.textMuted,
      _ => c.textPrimary,
    };
    // Saydam Material: dokunma izi kartın zemininin üstünde çizilir. Bütün
    // satırlar en az 48 yüksek: kartta aralıklar eşit kalır.
    return Material(
      type: MaterialType.transparency,
      child: TapRow(
        onTap: onTap,
        minHeight: AppSpacing.minTouch,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
          child: Row(
            children: [
              AgentAvatar(agent: e.agent, size: AppAvatar.step),
              const SizedBox(width: AppSpacing.titleGap),
              Expanded(
                child: Text(
                  activitySentence(l, a),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: color),
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Text(
                now ? l.teamNow : clockTime(e.ts),
                style: AppTextStyles.chip.copyWith(
                  color: c.textMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
