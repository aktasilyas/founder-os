import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/phase_tag.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';

TeamProjectSummary _project(TeamPhase phase, TeamStage stage, {String? gate}) =>
    TeamProjectSummary(
      id: 'p',
      name: 'Proje',
      idea: 'fikir',
      createdAt: DateTime.utc(2026, 11, 25),
      phase: phase,
      stage: stage,
      gate: gate,
    );

class _Parts extends StatelessWidget {
  const _Parts();

  static const _agents = [
    'arastirmaci',
    'sef',
    'gelistirici',
    'inceleyici',
    'kopru',
    'kullanici',
    'tasarimci',
  ];
  static const _sizes = [24.0, 32.0, 40.0, 44.0];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final projects = [
      _project(TeamPhase.working, TeamStage.research),
      _project(TeamPhase.awaitingDecision, TeamStage.scope, gate: 'kapsam'),
      _project(TeamPhase.failed, TeamStage.verify),
      _project(TeamPhase.stopped, TeamStage.develop),
      _project(TeamPhase.merged, TeamStage.merge),
    ];
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.m, bottom: AppSpacing.s),
      child: Text(
        text,
        style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
      ),
    );
    return ColoredBox(
      color: c.bgPage,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            title('AgentAvatar 24 / 32 / 40 / 44, soluk'),
            for (final agent in _agents)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s),
                child: Row(
                  children: [
                    for (final s in _sizes) ...[
                      AgentAvatar(agent: agent, size: s),
                      const SizedBox(width: AppSpacing.inner),
                    ],
                    AgentAvatar(agent: agent, size: 40, dimmed: true),
                  ],
                ),
              ),
            title('StageSegments'),
            for (final p in projects) ...[
              StageSegments(progress: stageProgress(p)),
              const SizedBox(height: AppSpacing.inner),
            ],
            title('PhaseTag liste'),
            Wrap(
              spacing: AppSpacing.s,
              runSpacing: AppSpacing.s,
              children: [for (final p in projects) PhaseTag(project: p)],
            ),
            title('PhaseTag detay'),
            Wrap(
              spacing: AppSpacing.s,
              runSpacing: AppSpacing.s,
              children: [
                for (final p in projects) PhaseTag(project: p, detailed: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  testWidgets('D-parcalar · avatar, aşama çubuğu, etiket', (t) async {
    t.view.physicalSize = const Size(780, 2300);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: buildAppTheme(),
          home: const Scaffold(body: SingleChildScrollView(child: _Parts())),
        ),
      ),
    );
    // Görseller gerçek zamanda çözülür.
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pumpAndSettle();
    await expectLater(find.byType(_Parts), matchesGoldenFile('D-parcalar.png'));
  });
}
