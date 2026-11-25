/// Köprünün gerçek yanıt biçimleri (bridge/README.md ve K2 raporu).
/// Sıra: eski → yeni; enum değerleri camelCase.
library;

Map<String, Object?> jobJson({
  String id = 'a1b2c3d4-0000-0000-0000-000000000001',
  String projectId = 'not-defteri',
  String stage = 'research',
  String status = 'done',
  String? result,
  String? error,
  String? decisionNote,
  String createdAt = '2026-11-25T14:58:00+00:00',
  String updatedAt = '2026-11-25T15:00:00+00:00',
}) => {
  'id': id,
  'projectId': projectId,
  'stage': stage,
  'input': 'Tek ekranlı basit bir not defteri',
  'status': status,
  'sessionId': null,
  'result': result,
  'error': error,
  'decisionNote': decisionNote,
  'createdAt': createdAt,
  'updatedAt': updatedAt,
};

Map<String, Object?> projectSummaryJson({
  String id = 'not-defteri',
  String name = 'Not Defteri',
  String idea = 'Tek ekranlı basit bir not defteri: not ekle, listele, sil.',
  String createdAt = '2026-11-25T14:57:00+00:00',
  Object? phase = 'awaitingDecision',
  Object? stage = 'scope',
  Object? gate = 'kapsam',
  Object? branch,
  Object? lastEventAt = '2026-11-25T15:03:00+00:00',
  Object? archivedAt,
}) => {
  'id': id,
  'name': name,
  'idea': idea,
  'createdAt': createdAt,
  'archivedAt': archivedAt,
  'phase': phase,
  'stage': stage,
  'gate': gate,
  'branch': branch,
  'lastEventAt': lastEventAt,
};

Map<String, Object?> projectDetailJson({
  List<Map<String, Object?>>? jobs,
  Map<String, Object?>? summary,
}) => {
  ...(summary ?? projectSummaryJson()),
  'jobs':
      jobs ??
      [
        jobJson(stage: 'research', status: 'done'),
        jobJson(
          id: 'a1b2c3d4-0000-0000-0000-000000000002',
          stage: 'scope',
          status: 'waitingGate',
          result: '# Kapsam\n\nÖneri: go\n',
          createdAt: '2026-11-25T15:00:00+00:00',
          updatedAt: '2026-11-25T15:03:00+00:00',
        ),
      ],
};

Map<String, Object?> eventJson({
  String jobId = 'a1b2c3d4-0000-0000-0000-000000000001',
  int globalId = 47,
  int seq = 1,
  String ts = '2026-11-25T14:58:10+00:00',
  String agent = 'arastirmaci',
  String type = 'tool',
  String text = 'WebSearch: serbest çalışan fatura',
  Object? stage = 'research',
}) => {
  'jobId': jobId,
  'seq': seq,
  'ts': ts,
  'agent': agent,
  'type': type,
  'text': text,
  'stage': stage,
  'globalId': globalId,
};
