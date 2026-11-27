/// Yol haritası maddesinin türü (köprü `feature|fix|request`).
enum TeamFeatureKind { feature, fix, request, unknown }

/// Yol haritası maddesinin durumu.
enum TeamFeatureState { pending, active, merged, dropped, unknown }

/// Süren maddenin kısa özeti (özetteki `roadmap.current`).
class TeamRoadmapCurrent {
  const TeamRoadmapCurrent({
    required this.seq,
    required this.title,
    required this.kind,
  });

  final int seq;
  final String title;
  final TeamFeatureKind kind;
}

/// Özet ve ayrıntıdaki yol haritası sayıları. Çıkarılan maddeler `total`'e
/// girmez. K4 köprüsü göndermezse `TeamProjectSummary.roadmap` null olur.
class TeamRoadmap {
  const TeamRoadmap({required this.total, required this.merged, this.current});

  final int total;
  final int merged;

  /// Süren madde yoksa null.
  final TeamRoadmapCurrent? current;
}

/// Ayrıntıdaki yol haritası maddesi (`features`, `seq` artan).
class TeamFeature {
  const TeamFeature({
    required this.seq,
    required this.kind,
    required this.title,
    required this.state,
    this.summary,
    this.refSeq,
  });

  final int seq;
  final TeamFeatureKind kind;
  final String title;
  final String? summary;

  /// Düzeltme ve istekler için bağlı olduğu maddenin sırası.
  final int? refSeq;
  final TeamFeatureState state;
}
