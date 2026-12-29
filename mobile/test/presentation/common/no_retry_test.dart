import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';

/// Varsayılan yeniden denemesi açık kap; her sağlayıcı yalnız kendi
/// okumasını yaptığı için sayaç ortaktır.
ProviderContainer _container(_Reads reads) => ProviderContainer(
  overrides: [
    ideaRepositoryProvider.overrideWithValue(_Ideas(reads)),
    briefRepositoryProvider.overrideWithValue(_Briefs(reads)),
    evidenceRepositoryProvider.overrideWithValue(_Evidence(reads)),
    experimentRepositoryProvider.overrideWithValue(_Experiments(reads)),
  ],
);

void _readsOnce<T>(String name, StreamProvider<T> provider) {
  testWidgets('$name: hata hemen görünür, yalnız "Yenile" yeniden okutur', (
    t,
  ) async {
    final reads = _Reads();
    final container = _container(reads);
    final sub = container.listen(provider, (_, _) {});
    await t.pump(const Duration(milliseconds: 10));
    expect(sub.read(), isA<AsyncError<T>>());
    expect(reads.count, 1);

    await t.pump(const Duration(seconds: 60));
    expect(sub.read(), isA<AsyncError<T>>());
    expect(reads.count, 1);

    container.invalidate(provider);
    await t.pump(const Duration(milliseconds: 10));
    expect(sub.read(), isA<AsyncData<T>>());
    expect(reads.count, 2);

    sub.close();
    container.dispose();
  });
}

void main() {
  _readsOnce('fikir listeleri', ideaListsProvider);
  _readsOnce('fikir', ideaProvider('x'));
  _readsOnce('geçmiş', ideaHistoryProvider('x'));
  _readsOnce('fikir kararı', ideaDecisionProvider('x'));
  _readsOnce('güncel dosya', currentBriefProvider('x'));
  _readsOnce('kanıtlar', ideaEvidenceProvider('x'));
  _readsOnce('kanıt özetleri', evidenceSummariesProvider);
  _readsOnce('hipotezler', ideaHypothesesProvider('x'));
  _readsOnce('deneyler', hypothesisExperimentsProvider('x'));
  _readsOnce('deney kararı', experimentDecisionProvider('x'));

  // Hatası ekranda yazılmaz; kurucunun "Yenile"si olmadığı için kendiliğinden
  // düzelmesi gerekir.
  testWidgets('"Dosyadan aktar" okuması yeniden denenir', (t) async {
    final reads = _Reads();
    final container = _container(reads);
    final sub = container.listen(evidenceImportableProvider('x'), (_, _) {});
    await t.pump(const Duration(milliseconds: 10));
    expect(reads.count, 1);

    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 10));
    expect(reads.count, 2);
    expect(sub.read().value, isTrue);

    sub.close();
    container.dispose();
  });
}

/// İlk okuma `Exception` verir, sonrakiler değer.
class _Reads {
  int count = 0;

  Stream<T> next<T>(T value) =>
      count++ == 0 ? Stream.error(Exception('disk')) : Stream.value(value);
}

/// Yalnız okumaları veren depolar; yazma çağrısı beklenmez.
class _Fake {
  _Fake(this.reads);

  final _Reads reads;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _Ideas extends _Fake implements IdeaRepository {
  _Ideas(super.reads);

  @override
  Stream<IdeaLists> watchLists() => reads.next(const IdeaLists([], [], []));

  @override
  Stream<Idea?> watchIdea(String id) => reads.next(null);

  @override
  Stream<List<IdeaEvent>> watchHistory(String ideaId) => reads.next(const []);

  @override
  Stream<IdeaDecision?> watchDecision(String ideaId) => reads.next(null);
}

class _Briefs extends _Fake implements BriefRepository {
  _Briefs(super.reads);

  @override
  Stream<BriefRecord?> watchCurrent(String ideaId) => reads.next(null);
}

class _Evidence extends _Fake implements EvidenceRepository {
  _Evidence(super.reads);

  @override
  Stream<List<Evidence>> watchForIdea(String ideaId) => reads.next(const []);

  @override
  Stream<Map<String, EvidenceSummary>> watchSummaries() => reads.next(const {});

  @override
  Stream<bool> watchImportable(String ideaId) => reads.next(true);
}

class _Experiments extends _Fake implements ExperimentRepository {
  _Experiments(super.reads);

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) =>
      reads.next(const []);

  @override
  Stream<List<Experiment>> watchExperiments(String hypothesisId) =>
      reads.next(const []);

  @override
  Stream<ExperimentDecision?> watchDecision(String experimentId) =>
      reads.next(null);
}
