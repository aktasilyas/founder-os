import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';

/// Araştırma dosyasından aktarımın sonucu.
typedef EvidenceImport = ({int added, int skipped});

/// Fikir kanıtı deposu. Her yazma kanıtı ve olayı aynı işlemde yazar.
abstract interface class EvidenceRepository {
  /// Fikrin kanıtları, kayıt sırasıyla.
  Stream<List<Evidence>> watchForIdea(String ideaId);

  /// Fikir kimliğine göre kanıt özetleri; kanıtı olmayan fikir yer almaz.
  /// Tabloya her yazımda yeni değer verir.
  Stream<Map<String, EvidenceSummary>> watchSummaries();

  /// Fikrin bu turda aktarılabilir kabul edilmiş dosyası var mı.
  /// [importFromBrief] ile aynı seçimi kullanır.
  Stream<bool> watchImportable(String ideaId);

  /// Elle kanıt ekler. Geçersiz alan: `ValidationError`; aynı anahtar:
  /// `DuplicateEvidenceError`; fikir yoksa: `NotFoundError`.
  Future<Evidence> addManual({
    required String ideaId,
    required Polarity polarity,
    required Strength strength,
    required String claim,
    required String sourceRef,
    required DateTime observedAt,
  });

  /// Bu turun kabul edilmiş dosyasından kanıt aktarır; tekrarlar atlanır.
  /// Dosya yoksa `BriefStateError`. `added = 0` ise ne kayıt ne olay yazılır.
  Future<EvidenceImport> importFromBrief(String ideaId);
}
