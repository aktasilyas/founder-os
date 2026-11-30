import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/evidence/drift_evidence_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/common/clock.dart';
import 'package:founder_os/domain/evidence/evidence.dart';

/// Elle bir kanıt ekler (ALPHA-A4 fikstürü). Varsayılan: destekleyen, orta.
/// Go kararını KANIT kuralından geçirmek için kullanılır.
Future<Evidence> addEvidence(
  AppDatabase db,
  Clock clock,
  String ideaId, {
  Polarity polarity = Polarity.supports,
  Strength strength = Strength.medium,
  String claim = 'Üç kullanıcı aynı sorunu anlattı',
  String sourceRef = 'Görüşme notları',
}) => DriftEvidenceRepository(db, userId: AppDatabase.localUserId, clock: clock)
    .addManual(
      ideaId: ideaId,
      polarity: polarity,
      strength: strength,
      claim: claim,
      sourceRef: sourceRef,
      observedAt: clock.now(),
    );
