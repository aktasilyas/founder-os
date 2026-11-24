import 'package:flutter/material.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

/// Sabit eylem çubuğu (A3, A7, A8): varsa bayat durum ya da hata satırı,
/// sonra eylemler.
class IssueActionBar extends StatelessWidget {
  const IssueActionBar({
    required this.issue,
    required this.onRefresh,
    required this.child,
    super.key,
  });

  final ActionIssue? issue;
  final VoidCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final issue = this.issue;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.bar),
        ),
        boxShadow: AppShadows.sheet,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.m,
          AppSpacing.screen,
          AppSpacing.l + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            switch (issue) {
              StaleIssue() => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s),
                child: StaleNotice(onRefresh: onRefresh),
              ),
              UnexpectedIssue(:final code, :final error) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s),
                child: LoadFailure(
                  error: error ?? code,
                  code: code,
                  onRefresh: onRefresh,
                ),
              ),
              // Bulunamadı eylemde `/fikirler`'e gider; çubukta satır yok.
              NotFoundIssue() || null => const SizedBox.shrink(),
            },
            child,
          ],
        ),
      ),
    );
  }
}
