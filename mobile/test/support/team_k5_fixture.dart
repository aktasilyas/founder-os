/// K5 köprü yanıt biçimleri (Contracts.cs ve ProjectEndpointsTests).
/// K4 JSON'u için `team_fixture.dart`; bu dosya yalnız K5 alanlarını ekler.
library;

import 'team_fixture.dart';

Map<String, Object?> usageTotalsJson({
  int inputTokens = 1200,
  int outputTokens = 340,
  int cacheReadTokens = 5000,
  int cacheWriteTokens = 800,
  Object? costUsd = 0.42,
  int durationMs = 61000,
  int turns = 7,
}) => {
  'inputTokens': inputTokens,
  'outputTokens': outputTokens,
  'cacheReadTokens': cacheReadTokens,
  'cacheWriteTokens': cacheWriteTokens,
  'costUsd': costUsd,
  'durationMs': durationMs,
  'turns': turns,
};

/// İki ajanlı kullanım raporu (`mimar` ve `gelistirici`).
Map<String, Object?> usageReportJson() => {
  'total': usageTotalsJson(
    inputTokens: 3000,
    outputTokens: 900,
    costUsd: 1.5,
    turns: 15,
  ),
  'byAgent': {
    'gelistirici': usageTotalsJson(
      inputTokens: 1800,
      outputTokens: 560,
      costUsd: 1.08,
      turns: 8,
    ),
    'mimar': usageTotalsJson(),
  },
};

Map<String, Object?> featureJson({
  int seq = 1,
  String kind = 'feature',
  String title = 'Not ekleme',
  Object? summary = 'Yeni not eklenir.',
  Object? refSeq,
  String state = 'pending',
}) => {
  'seq': seq,
  'kind': kind,
  'title': title,
  'summary': summary,
  'refSeq': refSeq,
  'state': state,
};

/// Dört madde: birleşmiş, aktif, bekleyen, çıkarılmış.
List<Map<String, Object?>> k5FeaturesJson() => [
  featureJson(seq: 1, title: 'Not ekleme', state: 'merged'),
  featureJson(seq: 2, title: 'Not listeleme', state: 'active'),
  featureJson(seq: 3, title: 'Not silme', state: 'pending'),
  featureJson(
    seq: 4,
    kind: 'fix',
    title: 'Boş not hatası',
    summary: null,
    refSeq: 1,
    state: 'dropped',
  ),
];

Map<String, Object?> roadmapJson({
  int total = 3,
  int merged = 1,
  Object? current = const {
    'seq': 2,
    'title': 'Not listeleme',
    'kind': 'feature',
  },
}) => {'total': total, 'merged': merged, 'current': current};

/// K5 işi: K4 alanları ve yeni alanlar.
Map<String, Object?> k5JobJson({
  String id = 'a1b2c3d4-0000-0000-0000-000000000003',
  String stage = 'develop',
  String status = 'done',
  Object? featureSeq = 2,
  Object? reason = 'initial',
  Object? note,
  Object? branch = 'fos/not-defteri/2',
  Object? model,
  Object? usage,
  Object? quality,
}) => {
  ...jobJson(id: id, stage: stage, status: status),
  'featureSeq': featureSeq,
  'reason': reason,
  'note': note,
  'branch': branch,
  'model': model,
  'usage': usage,
  'quality': quality,
};

Map<String, Object?> runUsageJson({String model = 'claude-opus-5-5'}) => {
  'model': model,
  ...usageTotalsJson(),
};

/// K5 proje ayrıntısı: plan onaylı, dört madde, iki ajanlı kullanım.
Map<String, Object?> k5DetailJson() => {
  ...projectSummaryJson(
    phase: 'working',
    stage: 'develop',
    gate: null,
    branch: 'fos/not-defteri/2',
  ),
  'roadmap': roadmapJson(),
  'jobs': [
    k5JobJson(
      id: 'a1b2c3d4-0000-0000-0000-000000000004',
      stage: 'plan',
      status: 'approved',
      featureSeq: null,
      branch: null,
    ),
    k5JobJson(
      stage: 'develop',
      status: 'running',
      reason: 'verifyFix',
      note: 'Testler kırmızı.',
      model: 'claude-opus-5-5-high',
      usage: runUsageJson(),
      quality: {
        'passed': false,
        'issues': ['Birim testi eksik.', 'Lint uyarısı.'],
        'fixable': true,
      },
    ),
  ],
  'features': k5FeaturesJson(),
  'usage': usageReportJson(),
};
