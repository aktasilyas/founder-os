import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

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
    jobs: jobs == null ? const [] : _list(jobs, _job),
  );
}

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
);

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
