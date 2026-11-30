import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';

/// Fikir kanıtı deposu; gerçeklemesi `app/bootstrap.dart` içinde bağlanır.
final evidenceRepositoryProvider = Provider<EvidenceRepository>(
  (ref) =>
      throw UnimplementedError('evidenceRepositoryProvider override edilmedi'),
);

/// Fikrin kanıtları, kayıt sırasıyla (ALPHA-A3). Her yazımda yeni değer.
final ideaEvidenceProvider = StreamProvider.autoDispose
    .family<List<Evidence>, String>(
      (ref, id) => ref.watch(evidenceRepositoryProvider).watchForIdea(id),
    );

/// Fikir kimliğine göre kanıt özetleri; havuz sırası ve kısa liste buna
/// bakar (ALPHA-A3).
final evidenceSummariesProvider = StreamProvider<Map<String, EvidenceSummary>>(
  (ref) => ref.watch(evidenceRepositoryProvider).watchSummaries(),
);

/// "Dosyadan aktar" düğmesi: A2'nin `watchImportable` akışı, yani aktarımla
/// aynı dosya seçimi (ALPHA-A3 sözleşme 3).
final evidenceImportableProvider = StreamProvider.autoDispose
    .family<bool, String>(
      (ref, id) => ref.watch(evidenceRepositoryProvider).watchImportable(id),
    );
