import 'package:meta/meta.dart';

import 'package:founder_os/domain/ideas/idea_status.dart';

/// Kırpılmış başlığın en çok uzunluğu (web: başlık 1-120 karakter).
const int ideaTitleMaxLength = 120;

/// Fikir (web: `ideas` satırı).
@immutable
final class Idea {
  const Idea({
    required this.id,
    required this.title,
    required this.pitch,
    required this.importance,
    required this.status,
    required this.revisitAt,
    required this.createdAt,
    required this.pooledAt,
    required this.researchStartedAt,
    required this.decidedAt,
  });

  final String id;
  final String title;
  final String pitch;
  final Importance importance;
  final IdeaStatus status;

  /// Yalnızca Park'ta dolu: yeniden bakma tarihi (UTC gün).
  final DateTime? revisitAt;
  final DateTime createdAt;
  final DateTime pooledAt;
  final DateTime? researchStartedAt;
  final DateTime? decidedAt;

  @override
  String toString() => 'Idea($id, $title, ${status.dbValue})';
}

/// Fikirler ekranının üç bölümü.
@immutable
final class IdeaLists {
  const IdeaLists(this.researching, this.pool, this.decided);

  /// `research_started_at` artan.
  final List<Idea> researching;

  /// Önem azalan, sonra `pooled_at` artan.
  final List<Idea> pool;

  /// `decided_at` azalan.
  final List<Idea> decided;

  bool get isEmpty => researching.isEmpty && pool.isEmpty && decided.isEmpty;
}

/// Olay kaydı satırı (yalnız eklenir).
@immutable
final class IdeaEvent {
  const IdeaEvent({
    required this.id,
    required this.type,
    required this.actor,
    required this.payload,
    required this.createdAt,
  });

  final int id;
  final String type;
  final String actor;
  final Map<String, Object?> payload;
  final DateTime createdAt;
}

/// Fikrin geçerli (kabul edilmiş) kararı.
@immutable
final class IdeaDecision {
  const IdeaDecision({
    required this.verdict,
    required this.rationale,
    required this.rejectedAlternative,
    required this.decidedAt,
  });

  final Verdict verdict;
  final String rationale;
  final String? rejectedAlternative;
  final DateTime decidedAt;
}
