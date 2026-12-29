import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_notice.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/no_retry.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';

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
      retry: noRetry,
    );

/// Hipotezin deneyleri, kayıt sırasıyla. Her yazımda yeni değer.
final hypothesisExperimentsProvider = StreamProvider.autoDispose
    .family<List<Experiment>, String>(
      (ref, hypothesisId) => ref
          .watch(experimentRepositoryProvider)
          .watchExperiments(hypothesisId),
      retry: noRetry,
    );

/// Deneyin kararı; yoksa null (BETA-B2). Her yazımda yeni değer.
final experimentDecisionProvider = StreamProvider.autoDispose
    .family<ExperimentDecision?, String>(
      (ref, experimentId) =>
          ref.watch(experimentRepositoryProvider).watchDecision(experimentId),
      retry: noRetry,
    );

/// Fikrin öne çıkan deney kaydı (V1-DENEY-3c); seçimi `experimentNotice`
/// yapar. Okumalardan biri hatalıysa hata, biri değer vermediyse yükleniyor:
/// kısmi veriyle seçim yapılmaz. Hata `hasError` ile aranır; önceki hatayı
/// taşıyan `AsyncLoading` de hata sayılır.
final experimentNoticeProvider = Provider.autoDispose
    .family<AsyncValue<ExperimentNotice>, String>((ref, ideaId) {
      final hypotheses = ref.watch(ideaHypothesesProvider(ideaId));
      final experiments = {
        for (final h in hypotheses.value ?? const <Hypothesis>[])
          h.id: ref.watch(hypothesisExperimentsProvider(h.id)),
      };
      final decisions = {
        for (final list in experiments.values)
          for (final e in list.value ?? const <Experiment>[])
            e.id: ref.watch(experimentDecisionProvider(e.id)),
      };

      final reads = <AsyncValue<Object?>>[
        hypotheses,
        ...experiments.values,
        ...decisions.values,
      ];
      for (final read in reads) {
        if (read.hasError) {
          return AsyncError(read.error!, read.stackTrace ?? StackTrace.empty);
        }
      }
      if (reads.any((read) => !read.hasValue)) return const AsyncLoading();

      return AsyncData(
        experimentNotice(
          hypotheses: hypotheses.requireValue,
          experimentsByHypothesis: {
            for (final MapEntry(:key, :value) in experiments.entries)
              key: value.requireValue,
          },
          decisionByExperiment: {
            for (final MapEntry(:key, :value) in decisions.entries)
              key: ?value.requireValue,
          },
          now: ref.watch(nowProvider).value ?? ref.watch(clockProvider).now(),
        ),
      );
    });
