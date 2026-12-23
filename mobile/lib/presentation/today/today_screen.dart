import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/daily_plan.dart';
import 'package:founder_os/domain/team/decision_queue.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/office_state.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';
import 'package:founder_os/presentation/team/new_project_sheet.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:founder_os/presentation/today/today_notifier.dart';
import 'package:founder_os/presentation/today/widgets/active_project_card.dart';
import 'package:founder_os/presentation/today/widgets/digest_card.dart';
import 'package:founder_os/presentation/today/widgets/goals_section.dart';
import 'package:founder_os/presentation/today/widgets/office_scene.dart';
import 'package:founder_os/presentation/today/widgets/office_status_row.dart';
import 'package:founder_os/presentation/today/widgets/pending_decision_card.dart';
import 'package:go_router/go_router.dart';

/// D1 · Bugün: ofis sahnesi, durum satırı, son 24 saat özeti, senden beklenen
/// kalemler, bugünün planı ve hedefler. Yalnız görünürken (sekme seçili,
/// üstünde sayfa yok, uygulama önde) köprüyü yoklar.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _foreground = true;
  bool _ticker = true;
  bool? _sent;

  @override
  void initState() {
    super.initState();
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
    _lifecycle = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = _isForeground(s);
        _sync();
      },
    );
  }

  static bool _isForeground(AppLifecycleState? s) =>
      s == null ||
      s == AppLifecycleState.resumed ||
      s == AppLifecycleState.inactive;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sekme seçili değilken ya da üstünde opak bir sayfa varken saat kapalı.
    _ticker = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  void _sync() {
    final visible = _ticker && _foreground;
    if (visible == _sent) return;
    _sent = visible;
    final notifier = ref.read(todayProvider.notifier);
    // Çizim sırasında sağlayıcı değişmesin.
    Future.microtask(() {
      if (mounted) notifier.setVisible(visible);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _reload() {
    ref.invalidate(activeProjectLimitProvider);
    return ref.read(todayProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final s = ref.watch(todayProvider);
    final now = ref.watch(clockProvider).now();
    final limit =
        ref.watch(activeProjectLimitProvider).value ??
        defaultActiveProjectLimit;
    final projects = s.liveProjects;
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.s,
          AppSpacing.screen,
          AppBottomNav.contentInset(context),
        ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayHeader(now),
                      style: AppTextStyles.label.copyWith(
                        color: c.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: Text(
                        l.todayTitle,
                        style: AppTextStyles.titleXl.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (projects != null && s.failure == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: StatusTag(
                    label: l.projectsActive(
                      activeProjectCount(projects),
                      limit,
                    ),
                    tone: StatusTone.research,
                    small: true,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          ..._body(context, s, now),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, TodayState s, DateTime now) {
    final l = AppLocalizations.of(context);
    final failure = s.failure;
    if (failure != null) return [_failure(context, failure)];
    final projects = s.liveProjects;
    if (projects == null) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: AppSpacing.emptyTop),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final office = s.office;
    // Kuyruğun tamamı, kendi sırasıyla: önce kapılar (K1–K4), sonra düşen ve
    // durdurulan (K5, K6). Çalışan proje yalnız plandadır.
    final pending = decisionQueue(projects, s.details, now);
    final plan = dailyPlan(projects, s.details, now);
    return [
      _OfficeCard(
        office: office,
        bubbleText: _bubbleText(l, office),
        status: officeStatusText(l, office, s.focus, s.events),
        onTap: () => s.focusId == null
            ? context.go('/projeler')
            : context.push('/proje/${s.focusId}'),
      ),
      // Köprü özeti tanımıyorsa (404) ya da özet okunamadıysa kart çizilmez.
      if (s.digest.digest case final digest? when s.digest.visible) ...[
        const SizedBox(height: AppSpacing.m),
        DigestCard(digest: digest),
      ],
      if (s.focusId == null) ...[
        const SizedBox(height: AppSpacing.m),
        PrimaryButton(
          label: l.projectsNew,
          onPressed: () => showNewProjectSheet(context),
        ),
      ],
      if (pending.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.m),
        _SectionTitle(title: l.todayPendingTitle, count: pending.length),
        const SizedBox(height: AppSpacing.inner),
        for (final (i, item) in pending.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.inner),
          PendingDecisionCard(
            key: ValueKey('pending-${item.project.id}'),
            item: item,
            detail: s.details[item.project.id],
            now: now,
            onOpen: () => context.push('/proje/${item.project.id}'),
          ),
        ],
      ],
      if (plan.items.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.m),
        _SectionTitle(title: l.todayPlanTitle, count: plan.items.length),
        const SizedBox(height: AppSpacing.inner),
        for (final (i, item) in plan.items.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.inner),
          ActiveProjectCard(
            key: ValueKey('active-project-${item.project.id}'),
            item: item,
            onTap: () => context.push('/proje/${item.project.id}'),
          ),
        ],
        if (plan.truncated > 0)
          _PlanMore(
            count: plan.truncated,
            onTap: () => context.go('/projeler'),
          ),
      ],
      // Köprü hedefleri tanımıyorsa (404) bölüm hiç çizilmez.
      if (s.goals.visible) ...[
        const SizedBox(height: AppSpacing.m),
        _SectionTitle(
          title: l.goalsTitle,
          count: groupGoals(s.goals.goals ?? const [])
              .fold(0, (n, g) => n + g.$2.length),
        ),
        const SizedBox(height: AppSpacing.inner),
        GoalsSection(state: s.goals),
      ],
    ];
  }

  /// Çalışan karakterin şimdiki etkinliği; yoksa bekleyenin balonu.
  String? _bubbleText(AppLocalizations l, OfficeState office) {
    for (final d in office.desks) {
      if (d.pose == Pose.working) {
        final bubble = d.bubble;
        return bubble == null ? null : activitySentence(l, bubble);
      }
    }
    for (final d in office.desks) {
      if (d.waitingBubble) return l.officeWaitingBubble;
    }
    return null;
  }

  /// Ofis kartının yerinde K3'teki ileti ve düğme (D2 ile aynı).
  Widget _failure(BuildContext context, TeamFailure failure) {
    final l = AppLocalizations.of(context);
    return switch (failure) {
      NotConfigured() => _Message(
        text: l.bridgeNotConfigured,
        action: l.goToSettings,
        onAction: () => context.go('/ayarlar'),
      ),
      Unauthorized() => _Message(
        text: l.bridgeUnauthorized,
        action: l.goToSettings,
        onAction: () => context.go('/ayarlar'),
      ),
      Unreachable() => _Message(
        text: l.bridgeUnreachableHint,
        action: l.retry,
        onAction: _reload,
      ),
      _ => LoadFailure(
        error: TeamException(failure),
        code: 'today',
        onRefresh: _reload,
      ),
    };
  }
}

/// Ofis kartı: sahne ve durum satırı; dokununca odak projenin detayı.
class _OfficeCard extends StatelessWidget {
  const _OfficeCard({
    required this.office,
    required this.bubbleText,
    required this.status,
    required this.onTap,
  });

  final OfficeState office;
  final String? bubbleText;
  final (String, String) status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.card);
    final (title, subtitle) = status;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: c.bgCard,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('office-card'),
          onTap: onTap,
          child: Semantics(
            button: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OfficeScene(state: office, bubbleText: bubbleText),
                OfficeStatusRow(
                  mood: office.mood,
                  title: title,
                  subtitle: subtitle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        StatusTag(label: '$count', tone: StatusTone.hold, small: true),
      ],
    );
  }
}

/// Plana sığmayan projelerin satırı ("+1 proje daha"); Projeler'i açar.
class _PlanMore extends StatelessWidget {
  const _PlanMore({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        key: const ValueKey('plan-more'),
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          foregroundColor: c.accentStrong,
          textStyle: AppTextStyles.label,
        ),
        child: Text(AppLocalizations.of(context).todayPlanMore(count)),
      ),
    );
  }
}

/// Ortada tek cümle ve altında birincil düğme (ayarsız, 401, ulaşılamadı).
class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.action,
    required this.onAction,
  });

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.emptyTop),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.l),
          PrimaryButton(label: action, onPressed: onAction),
        ],
      ),
    );
  }
}
