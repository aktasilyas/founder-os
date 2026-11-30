import 'dart:async';

import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';

/// Akışları elle sürülen kanıt deposu: yükleniyor ve hata hâllerini sınamak
/// için. Varsayılan: boş liste, boş özet, aktarılamaz.
class FakeEvidenceRepository implements EvidenceRepository {
  FakeEvidenceRepository({this.forIdea, this.summaries, this.add});

  /// Fikrin kanıt akışı; null ise boş liste.
  final Stream<List<Evidence>> Function()? forIdea;

  /// Özet akışı; null ise boş harita.
  final Stream<Map<String, EvidenceSummary>> Function()? summaries;

  /// Elle ekleme; null ise çağrı desteklenmez.
  final Future<Evidence> Function()? add;

  int summaryCalls = 0;

  @override
  Stream<List<Evidence>> watchForIdea(String ideaId) =>
      forIdea?.call() ?? Stream.value(const []);

  @override
  Stream<Map<String, EvidenceSummary>> watchSummaries() {
    summaryCalls++;
    return summaries?.call() ?? Stream.value(const {});
  }

  @override
  Stream<bool> watchImportable(String ideaId) => Stream.value(false);

  @override
  Future<Evidence> addManual({
    required String ideaId,
    required Polarity polarity,
    required Strength strength,
    required String claim,
    required String sourceRef,
    required DateTime observedAt,
  }) => add?.call() ?? (throw UnimplementedError());

  @override
  Future<EvidenceImport> importFromBrief(String ideaId) =>
      throw UnimplementedError();
}
