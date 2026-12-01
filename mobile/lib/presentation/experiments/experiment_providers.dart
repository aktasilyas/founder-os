import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';

/// Hipotez ve deney deposu (BETA-B1); gerçeklemesi `app/bootstrap.dart`
/// içinde bağlanır.
final experimentRepositoryProvider = Provider<ExperimentRepository>(
  (ref) => throw UnimplementedError(
    'experimentRepositoryProvider override edilmedi',
  ),
);

/// Fikrin hipotezleri, kayıt sırasıyla. Her yazımda yeni değer.
final ideaHypothesesProvider = StreamProvider.autoDispose
    .family<List<Hypothesis>, String>(
      (ref, ideaId) =>
          ref.watch(experimentRepositoryProvider).watchHypotheses(ideaId),
    );

/// Hipotezin deneyleri, kayıt sırasıyla. Her yazımda yeni değer.
final hypothesisExperimentsProvider = StreamProvider.autoDispose
    .family<List<Experiment>, String>(
      (ref, hypothesisId) => ref
          .watch(experimentRepositoryProvider)
          .watchExperiments(hypothesisId),
    );

/// Deneyin kararı; yoksa null (BETA-B2). Her yazımda yeni değer.
final experimentDecisionProvider = StreamProvider.autoDispose
    .family<ExperimentDecision?, String>(
      (ref, experimentId) =>
          ref.watch(experimentRepositoryProvider).watchDecision(experimentId),
    );
