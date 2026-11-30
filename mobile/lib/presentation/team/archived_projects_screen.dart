import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// ARSIV-1 · Arşivlenen projeler: köprünün `?archived=true` listesi, köprünün
/// sırasıyla (oluşturma tarihine göre, yeniden eskiye). Salt okunur; satıra
/// dokunmak bir şey yapmaz, arşivden geri alma yoktur.
class ArchivedProjectsScreen extends ConsumerWidget {
  const ArchivedProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final projects = ref.watch(archivedProjectsProvider);
    final Widget body;
    if (projects.hasValue) {
      final list = projects.requireValue;
      body = list.isEmpty
          ? Text(
              l.archiveEmpty,
              style: AppTextStyles.body.copyWith(color: c.textSecondary),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, p) in list.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.inner),
                  _ArchivedRow(key: ValueKey('archived-${p.id}'), project: p),
                ],
              ],
            );
    } else if (projects.hasError) {
      body = LoadFailure(
        error: projects.error!,
        code: 'projects-archive',
        onRefresh: () => ref.invalidate(archivedProjectsProvider),
      );
    } else {
      body = const Padding(
        padding: EdgeInsets.only(top: AppSpacing.emptyTop),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.l + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          ScreenHeader(title: l.archiveTitle),
          const SizedBox(height: AppSpacing.inner),
          body,
        ],
      ),
    );
  }
}

/// Ad, fikrin ilk satırı, kaldırılma tarihi (varsa) ve son evre.
class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({required this.project, super.key});

  final TeamProjectSummary project;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final archivedAt = project.archivedAt;
    final meta = AppTextStyles.label.copyWith(
      color: c.textMuted,
      fontWeight: FontWeight.w400,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              project.name,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              project.idea.split('\n').first.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s),
            if (archivedAt != null)
              Text(l.archiveArchivedOn(shortDate(archivedAt)), style: meta),
            Text(l.archiveLastStage(stageName(l, project.stage)), style: meta),
          ],
        ),
      ),
    );
  }
}
