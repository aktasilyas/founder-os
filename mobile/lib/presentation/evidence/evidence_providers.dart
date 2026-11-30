import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';

/// Fikir kanıtı deposu; gerçeklemesi `app/bootstrap.dart` içinde bağlanır.
final evidenceRepositoryProvider = Provider<EvidenceRepository>(
  (ref) =>
      throw UnimplementedError('evidenceRepositoryProvider override edilmedi'),
);
