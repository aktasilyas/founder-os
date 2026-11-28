import 'package:collection/collection.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';

/// Kısaltılmış token sayısının birimi; metni l10n kurar ("980 bin",
/// "1,8 Mn").
enum TokenUnit { none, thousand, million }

/// [compactTokens] sonucu: sayının yazımı (ondalık ayırıcı virgül) ve birimi.
typedef CompactTokens = ({String text, TokenUnit unit});

/// D17 sayı biçimi: 1.000 altı olduğu gibi; binler tam sayıya yuvarlanır
/// ("980 bin"); milyonlar tek ondalıkla, `,0` yazılmadan ("1,8 Mn", "1 Mn").
/// Bine yuvarlanınca 1.000 bin olacak sayı milyon yazılır.
CompactTokens compactTokens(int n) {
  if (n < 1000) return (text: '$n', unit: TokenUnit.none);
  if (n < 999500) {
    return (text: '${(n / 1000).round()}', unit: TokenUnit.thousand);
  }
  final tenths = (n / 100000).round();
  final whole = tenths ~/ 10;
  final fraction = tenths % 10;
  return (
    text: fraction == 0 ? '$whole' : '$whole,$fraction',
    unit: TokenUnit.million,
  );
}

/// Model kimliğinin ailesi ("claude-sonnet-5-5" -> "Sonnet"); tanınmayan
/// kimlik olduğu gibi, boşsa null.
String? modelFamily(String? model) {
  final m = model?.trim() ?? '';
  if (m.isEmpty) return null;
  final lower = m.toLowerCase();
  for (final family in const ['Opus', 'Sonnet', 'Haiku', 'Fable']) {
    if (lower.contains(family.toLowerCase())) return family;
  }
  return m;
}

/// Toplam token: girdi + çıktı + önbellek okuma + önbellek yazma.
int totalTokensOf(TeamUsageTotals t) =>
    t.inputTokens + t.outputTokens + t.cacheReadTokens + t.cacheWriteTokens;

int _runTokens(TeamRunUsage u) =>
    u.inputTokens + u.outputTokens + u.cacheReadTokens + u.cacheWriteTokens;

/// "Role göre" satırı.
class AgentUsage {
  const AgentUsage({
    required this.agent,
    required this.tokens,
    required this.share,
    this.model,
  });

  /// Köprünün ajan adı; bilinmeyen ad olduğu gibi.
  final String agent;
  final int tokens;

  /// En büyük ajana oranı (0–1).
  final double share;

  /// O ajanın `usage` taşıyan son işinin model ailesi; yoksa null.
  final String? model;
}

/// "İşe göre" satırı. [seq] null ise kuruluş koşuları ("Kuruluş").
class FeatureUsage {
  const FeatureUsage({
    required this.seq,
    required this.tokens,
    required this.duration,
    this.title,
    this.fixRounds = 0,
    this.running = false,
    this.stuck = false,
    this.stages = const [],
  });

  final int? seq;
  final String? title;
  final int tokens;
  final Duration duration;

  /// `verifyFix`, `reviewFix`, `userFix` nedenli (koşmuş) iş sayısı.
  final int fixRounds;

  /// Madde sürüyor (`active`).
  final bool running;

  /// Süren maddenin son işi düşmüş, iptal edilmiş ya da reddedilmiş
  /// (`FeatureStatus.stuck` ile aynı kural).
  final bool stuck;

  /// Yalnız kuruluş satırında: geçen aşamalar, ilk görülme sırasıyla.
  final List<TeamStage> stages;
}

/// D17 özeti; yalnız `GET /api/projects/{id}` yanıtından türetilir.
class UsageSummary {
  const UsageSummary({
    required this.runs,
    required this.totalTokens,
    required this.duration,
    required this.costUsd,
    required this.agents,
    required this.features,
    this.merged,
    this.featureTotal,
  });

  /// `usage` taşıyan iş sayısı.
  final int runs;
  final int totalTokens;
  final Duration duration;
  final double costUsd;

  /// Yol haritası sayıları; yol haritası yoksa ikisi de null.
  final int? merged;
  final int? featureTotal;
  final List<AgentUsage> agents;
  final List<FeatureUsage> features;
}

const _fixReasons = {
  TeamJobReason.verifyFix,
  TeamJobReason.reviewFix,
  TeamJobReason.userFix,
};

const _stuckStatuses = {
  TeamJobStatus.failed,
  TeamJobStatus.cancelled,
  TeamJobStatus.rejected,
};

/// Aşamanın işini yapan ajan (köprü işleri `kopru`).
String _stageAgent(TeamStage stage) => switch (stage) {
  TeamStage.research => 'arastirmaci',
  TeamStage.scope => 'sef',
  TeamStage.plan || TeamStage.spec => 'mimar',
  TeamStage.develop => 'gelistirici',
  TeamStage.review => 'inceleyici',
  TeamStage.verify || TeamStage.merge || TeamStage.unknown => 'kopru',
};

/// Projenin harcama özeti; K4 köprüsünde (`usage` null) null.
UsageSummary? usageSummary(TeamProject p) {
  final report = p.usage;
  if (report == null) return null;
  final runs = [
    for (final j in p.jobs)
      if (j.usage != null) j,
  ];

  final lastModel = <String, String?>{};
  for (final j in runs) {
    lastModel[_stageAgent(j.stage)] = modelFamily(j.usage!.model);
  }
  final agents = [
    for (final e in report.byAgent.entries) (e.key, totalTokensOf(e.value)),
  ]..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  final top = agents.isEmpty ? 0 : agents.first.$2;

  final byFeature = <int?, List<TeamJob>>{};
  for (final j in runs) {
    byFeature.putIfAbsent(j.featureSeq, () => []).add(j);
  }
  final order = [
    for (final f in p.features)
      if (byFeature.containsKey(f.seq)) f.seq,
  ];
  final extra =
      byFeature.keys.whereType<int>().where((s) => !order.contains(s)).toList()
        ..sort();
  FeatureUsage row(int? seq, List<TeamJob> jobs) {
    TeamFeature? feature;
    for (final f in p.features) {
      if (f.seq == seq) feature = f;
    }
    final running = feature?.state == TeamFeatureState.active;
    // Durumu, usage taşımayan işler dahil maddenin son işi belirler.
    final last = seq == null
        ? null
        : p.jobs.where((j) => j.featureSeq == seq).lastOrNull;
    return FeatureUsage(
      seq: seq,
      title: feature?.title,
      tokens: jobs.fold(0, (s, j) => s + _runTokens(j.usage!)),
      duration: Duration(
        milliseconds: jobs.fold(0, (s, j) => s + j.usage!.durationMs),
      ),
      fixRounds: jobs.where((j) => _fixReasons.contains(j.reason)).length,
      running: running,
      stuck: running && _stuckStatuses.contains(last?.status),
      stages: seq != null
          ? const []
          : [for (final j in jobs) j.stage]
                .fold(<TeamStage>[], (l, s) => l.contains(s) ? l : (l..add(s))),
    );
  }

  final roadmap = p.roadmap;
  return UsageSummary(
    runs: runs.length,
    totalTokens: totalTokensOf(report.total),
    duration: Duration(milliseconds: report.total.durationMs),
    costUsd: report.total.costUsd,
    merged: roadmap?.merged,
    featureTotal: roadmap?.total,
    agents: [
      for (final (agent, tokens) in agents)
        AgentUsage(
          agent: agent,
          tokens: tokens,
          share: top == 0 ? 0 : tokens / top,
          model: lastModel[agent],
        ),
    ],
    features: [
      for (final seq in [...order, ...extra]) row(seq, byFeature[seq]!),
      if (byFeature[null] case final setup?) row(null, setup),
    ],
  );
}
