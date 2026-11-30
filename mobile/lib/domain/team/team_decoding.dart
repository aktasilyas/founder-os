import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';

/// Köprü JSON'unu modele çevirir. Bilinmeyen enum değeri `unknown` olur;
/// eksik ya da yanlış türde zorunlu alan `FormatException` atar.
TeamProject decodeProject(Map<String, Object?> json) {
  final jobs = json['jobs'];
  return TeamProject(
    id: _string(json, 'id'),
    name: _string(json, 'name'),
    idea: _string(json, 'idea'),
    createdAt: _date(json, 'createdAt'),
    phase: _phase(json['phase']),
    stage: _stage(json['stage']),
    gate: _optString(json, 'gate'),
    branch: _optString(json, 'branch'),
    lastEventAt: _optDate(json, 'lastEventAt'),
    archivedAt: _optDate(json, 'archivedAt'),
    lastActivity: _lastActivity(json['lastActivity']),
    roadmap: _roadmap(json['roadmap']),
    sourceIdeaId: _lenientString(json['sourceIdeaId']),
    jobs: jobs == null ? const [] : _list(jobs, _job),
    features: _features(json['features']),
    usage: _usageReport(json['usage']),
  );
}

/// Tek yol haritası maddesi (`POST /requests` yanıtı). Köprü maddeyi az önce
/// yarattığı için `seq` ya da `title` yoksa `FormatException` atar.
TeamFeature decodeFeature(Map<String, Object?> json) {
  final seq = _lenientInt(json['seq']);
  final title = _lenientString(json['title']);
  if (seq == null || title == null) {
    throw const FormatException('Madde eksik: seq ya da title.');
  }
  return _feature(json, seq, title);
}

/// Tek iş (`POST /api/jobs/{id}/retry` yanıtı); zorunlu alan eksikse
/// `FormatException` atar.
TeamJob decodeJob(Map<String, Object?> json) => _job(json);

List<TeamProjectSummary> decodeProjectList(Object? json) =>
    _list(json, _summary);

TeamEvent decodeEvent(Map<String, Object?> json) => TeamEvent(
  jobId: _string(json, 'jobId'),
  globalId: _int(json, 'globalId'),
  seq: _int(json, 'seq'),
  ts: _date(json, 'ts'),
  agent: _string(json, 'agent'),
  type: _eventType(_string(json, 'type')),
  text: _string(json, 'text', allowEmpty: true),
  stage: _stage(json['stage']),
  featureSeq: _lenientInt(json['featureSeq']),
);

/// Eski köprülerde alan yoktur; bozuk değer de listeyi düşürmez, null olur.
TeamLastActivity? _lastActivity(Object? raw) {
  if (raw is! Map<String, Object?>) return null;
  try {
    return TeamLastActivity(
      agent: _string(raw, 'agent'),
      type: _eventType(raw['type']),
      text: _string(raw, 'text', allowEmpty: true),
      ts: _date(raw, 'ts'),
      stage: _stage(raw['stage']),
    );
  } on FormatException {
    return null;
  }
}

TeamProjectSummary _summary(Map<String, Object?> json) => decodeProject(json);

TeamJob _job(Map<String, Object?> json) => TeamJob(
  id: _string(json, 'id'),
  projectId: _string(json, 'projectId'),
  stage: _stage(json['stage']),
  status: _jobStatus(json['status']),
  result: _optString(json, 'result'),
  error: _optString(json, 'error'),
  decisionNote: _optString(json, 'decisionNote'),
  createdAt: _date(json, 'createdAt'),
  updatedAt: _date(json, 'updatedAt'),
  featureSeq: _lenientInt(json['featureSeq']),
  reason: json['reason'] == null
      ? TeamJobReason.initial
      : _byName(TeamJobReason.values, json['reason'], TeamJobReason.unknown),
  note: _lenientString(json['note']),
  branch: _lenientString(json['branch']),
  model: _lenientString(json['model']),
  usage: _runUsage(json['usage']),
  quality: _quality(json['quality']),
);

// K5 alanları gevşek çözülür (R7): eksik ya da bozuk değer null/boş olur,
// hiçbir zaman istisna atmaz.

int? _lenientInt(Object? raw) => raw is int ? raw : null;

String? _lenientString(Object? raw) => raw is String ? raw : null;

int _count(Object? raw) => raw is num ? raw.toInt() : 0;

double _amount(Object? raw) => raw is num ? raw.toDouble() : 0;

TeamRoadmap? _roadmap(Object? raw) {
  if (raw is! Map<String, Object?>) return null;
  final total = _lenientInt(raw['total']);
  final merged = _lenientInt(raw['merged']);
  if (total == null || merged == null) return null;
  final current = raw['current'];
  TeamRoadmapCurrent? parsed;
  if (current is Map<String, Object?>) {
    final seq = _lenientInt(current['seq']);
    final title = _lenientString(current['title']);
    if (seq != null && title != null) {
      parsed = TeamRoadmapCurrent(
        seq: seq,
        title: title,
        kind: _byName(
          TeamFeatureKind.values,
          current['kind'],
          TeamFeatureKind.unknown,
        ),
      );
    }
  }
  return TeamRoadmap(total: total, merged: merged, current: parsed);
}

/// Bozuk madde atlanır; liste bozuksa boş olur.
List<TeamFeature> _features(Object? raw) {
  if (raw is! List<Object?>) return const [];
  final items = <TeamFeature>[];
  for (final item in raw) {
    if (item is! Map<String, Object?>) continue;
    final seq = _lenientInt(item['seq']);
    final title = _lenientString(item['title']);
    if (seq == null || title == null) continue;
    items.add(_feature(item, seq, title));
  }
  items.sort((a, b) => a.seq.compareTo(b.seq));
  return items;
}

TeamFeature _feature(Map<String, Object?> item, int seq, String title) =>
    TeamFeature(
      seq: seq,
      kind: _byName(
        TeamFeatureKind.values,
        item['kind'],
        TeamFeatureKind.unknown,
      ),
      title: title,
      summary: _lenientString(item['summary']),
      refSeq: _lenientInt(item['refSeq']),
      state: _byName(
        TeamFeatureState.values,
        item['state'],
        TeamFeatureState.unknown,
      ),
    );

TeamUsageTotals _usageTotals(Map<String, Object?> raw) => TeamUsageTotals(
  inputTokens: _count(raw['inputTokens']),
  outputTokens: _count(raw['outputTokens']),
  cacheReadTokens: _count(raw['cacheReadTokens']),
  cacheWriteTokens: _count(raw['cacheWriteTokens']),
  costUsd: _amount(raw['costUsd']),
  durationMs: _count(raw['durationMs']),
  turns: _count(raw['turns']),
);

TeamUsageReport? _usageReport(Object? raw) {
  if (raw is! Map<String, Object?>) return null;
  final total = raw['total'];
  final byAgent = raw['byAgent'];
  return TeamUsageReport(
    total: total is Map<String, Object?>
        ? _usageTotals(total)
        : const TeamUsageTotals(),
    byAgent: {
      if (byAgent is Map<String, Object?>)
        for (final e in byAgent.entries)
          if (e.value is Map<String, Object?>)
            e.key: _usageTotals(e.value! as Map<String, Object?>),
    },
  );
}

TeamRunUsage? _runUsage(Object? raw) {
  if (raw is! Map<String, Object?>) return null;
  return TeamRunUsage(
    model: _lenientString(raw['model']),
    inputTokens: _count(raw['inputTokens']),
    outputTokens: _count(raw['outputTokens']),
    cacheReadTokens: _count(raw['cacheReadTokens']),
    cacheWriteTokens: _count(raw['cacheWriteTokens']),
    costUsd: _amount(raw['costUsd']),
    durationMs: _count(raw['durationMs']),
    turns: _count(raw['turns']),
  );
}

TeamQuality? _quality(Object? raw) {
  if (raw is! Map<String, Object?>) return null;
  final passed = raw['passed'];
  if (passed is! bool) return null;
  final issues = raw['issues'];
  return TeamQuality(
    passed: passed,
    issues: [if (issues is List<Object?>) ...issues.whereType<String>()],
    fixable: raw['fixable'] == true,
  );
}

List<T> _list<T>(Object? json, T Function(Map<String, Object?>) decode) {
  if (json is! List<Object?>) {
    throw const FormatException('Liste bekleniyordu.');
  }
  return [
    for (final item in json)
      if (item is Map<String, Object?>)
        decode(item)
      else
        throw const FormatException('Liste öğesi nesne değil.'),
  ];
}

String _string(
  Map<String, Object?> json,
  String key, {
  bool allowEmpty = false,
}) {
  final value = json[key];
  if (value is! String || (!allowEmpty && value.isEmpty)) {
    throw FormatException('Alan eksik ya da geçersiz: $key');
  }
  return value;
}

String? _optString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('Alan geçersiz: $key');
  return value;
}

int _int(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Alan eksik ya da geçersiz: $key');
  return value;
}

DateTime _date(Map<String, Object?> json, String key) {
  final value = _string(json, key);
  final parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('Tarih geçersiz: $key');
  return parsed.toUtc();
}

DateTime? _optDate(Map<String, Object?> json, String key) =>
    json[key] == null ? null : _date(json, key);

T _byName<T extends Enum>(List<T> values, Object? raw, T fallback) {
  if (raw is! String) return fallback;
  for (final v in values) {
    if (v.name == raw && v != fallback) return v;
  }
  return fallback;
}

TeamPhase _phase(Object? raw) =>
    _byName(TeamPhase.values, raw, TeamPhase.unknown);
TeamStage _stage(Object? raw) =>
    _byName(TeamStage.values, raw, TeamStage.unknown);
TeamJobStatus _jobStatus(Object? raw) =>
    _byName(TeamJobStatus.values, raw, TeamJobStatus.unknown);
TeamEventType _eventType(Object? raw) =>
    _byName(TeamEventType.values, raw, TeamEventType.unknown);
