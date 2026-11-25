import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/team_text.dart';

/// Projenin evre etiketi. Listede (D1, D2) kısa, detayda (D3-D6) uzun metin.
class PhaseTag extends StatelessWidget {
  const PhaseTag({required this.project, this.detailed = false, super.key});

  final TeamProjectSummary project;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = phaseTagFor(
      AppLocalizations.of(context),
      project,
      detailed: detailed,
    );
    return StatusTag(label: label, tone: tone, small: true);
  }
}
