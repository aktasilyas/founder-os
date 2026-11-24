import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// A3 · Fikir detayı. Geçici: yalnızca geri düğmesi ve başlık (Görev 8 doldurur).
class IdeaDetailScreen extends ConsumerWidget {
  const IdeaDetailScreen({required this.ideaId, super.key});

  final String ideaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final idea = ref.watch(ideaProvider(ideaId)).value;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: l.back,
                style: IconButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                  backgroundColor: c.bgCard,
                ),
                onPressed: () => context.pop(),
                icon: Icon(LucideIcons.chevron_left, color: c.textPrimary),
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            if (idea != null)
              Text(
                idea.title,
                style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
              ),
          ],
        ),
      ),
    );
  }
}
