// BETA-B3 fikstürü: GO kapısının negatif test paketi için sentetik veri.
// Yalnız `main`'deki depo ve veritabanı API'leri; ürün koduna dokunmaz.
// Mock yalnız test verisidir; gerçek kanıt ya da ticari GO sayılmaz.
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/experiments/drift_experiment_repository.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../support/fixed_clock.dart';
import '../support/test_database.dart';

const local = AppDatabase.localUserId;
const other = 'b3-other';

/// Fikstürün başlangıç anı; deney bu anda kurulur.
final t0 = DateTime.utc(2026, 12, 1, 12);
final _nextWeek = DateTime.utc(2026, 12, 8);

/// Anlık görüntüye giren tablolar. `events` eklenme sırasıyla (rowid),
/// ötekiler kimliğe göre.
const snapshotTables = [
  'ideas',
  'decisions',
  'suggestions',
  'idea_evidence',
  'hypotheses',
  'experiments',
  'experiment_decisions',
  'events',
];

/// Bir test için kurulan dünya: bellek içi veritabanı, sabit saat, iki
/// sahibin deposu.
final class GoGateFixture {
  GoGateFixture._(this.clock, this.db);

  final FixedClock clock;
  final AppDatabase db;
  late final DriftExperimentRepository repo = repoFor(local, 'l');
  late final DriftExperimentRepository otherRepo = repoFor(other, 'o');

  static Future<GoGateFixture> open() async {
    final clock = FixedClock(t0);
    final f = GoGateFixture._(clock, memoryDatabase(clock));
    await f.db.customStatement(
      'INSERT INTO users (id, name, created_at) VALUES (?, ?, ?)',
      [other, '', t0.millisecondsSinceEpoch],
    );
    return f;
  }

  Future<void> close() => db.close();

  int get nowMs => clock.now().millisecondsSinceEpoch;

  DriftExperimentRepository repoFor(String userId, String prefix) {
    var n = 0;
    return DriftExperimentRepository(
      db,
      userId: userId,
      clock: clock,
      newId: () => '$prefix${++n}',
    );
  }

  /// Fikri doğrudan yazar; `go`, `no_go`, `parked` karar zamanı taşır.
  Future<void> insertIdea(
    String id, {
    String owner = local,
    IdeaStatus status = IdeaStatus.go,
  }) {
    final ms = t0.millisecondsSinceEpoch;
    return db.customStatement(
      'INSERT INTO ideas (id, owner_id, title, importance, status, created_at, '
      'pooled_at, research_started_at, decided_at) '
      'VALUES (?, ?, ?, 2, ?, ?, ?, ?, ?)',
      [
        id,
        owner,
        'Sentetik fikir $id',
        status.dbValue,
        ms,
        ms,
        status == IdeaStatus.pool ? null : ms,
        switch (status) {
          IdeaStatus.go || IdeaStatus.noGo || IdeaStatus.parked => ms,
          _ => null,
        },
      ],
    );
  }

  /// Fikrin durumunu ham SQL ile değiştirir (yeniden açma ya da başka karar).
  Future<void> setIdeaStatus(String id, IdeaStatus status) =>
      db.customStatement(
        'UPDATE ideas SET status = ?, decided_at = ? WHERE id = ?',
        [
          status.dbValue,
          switch (status) {
            IdeaStatus.go || IdeaStatus.noGo || IdeaStatus.parked => nowMs,
            _ => null,
          },
          id,
        ],
      );

  /// Kanıt satırı (ham SQL; B1/A2 şeması). `brief` türü için
  /// [briefSuggestionId] gerekir.
  Future<void> insertEvidence(
    String id, {
    String owner = local,
    String ideaId = 'i1',
    String kind = 'manual',
    String polarity = 'supports',
    String strength = 'medium',
    DateTime? observedAt,
    String? briefSuggestionId,
  }) => db.customStatement(
    'INSERT INTO idea_evidence (id, owner_id, idea_id, kind, polarity, '
    'strength, claim, source_ref, observed_at, brief_suggestion_id, '
    'dedupe_key, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      id,
      owner,
      ideaId,
      kind,
      polarity,
      strength,
      'Sentetik iddia $id',
      'sentetik-kaynak-$id',
      (observedAt ?? t0).millisecondsSinceEpoch,
      briefSuggestionId,
      'dedupe-$id',
      t0.millisecondsSinceEpoch,
    ],
  );

  /// `brief` kanıtının bağlanacağı kabul edilmiş araştırma önerisi.
  Future<void> insertBriefSuggestion(
    String id, {
    String ideaId = 'i1',
  }) => db.customStatement(
    'INSERT INTO suggestions (id, owner_id, idea_id, kind, payload, '
    'status, source, created_at, resolved_at) '
    "VALUES (?, ?, ?, 'research_brief', '{}', 'accepted', 'agent:b3', ?, ?)",
    [id, local, ideaId, t0.millisecondsSinceEpoch, t0.millisecondsSinceEpoch],
  );

  /// [ideaId] fikrine hipotez ve deney (depo üzerinden). Varsayılan eşikler:
  /// `higher_is_better` başarı 3, durdurma 1; `lower_is_better` başarı 1,
  /// durdurma 3.
  Future<Experiment> addExperiment({
    String ideaId = 'i1',
    Direction direction = Direction.higherIsBetter,
    DriftExperimentRepository? by,
  }) async {
    final r = by ?? repo;
    final h = await r.addHypothesis(
      ideaId: ideaId,
      kind: HypothesisKind.willingnessToPay,
      statement: 'Kurucular aylık öder',
    );
    final higher = direction == Direction.higherIsBetter;
    return r.addExperiment(
      hypothesisId: h.id,
      method: 'Beş görüşme',
      metric: 'ödeme isteyen görüşme',
      unit: 'kişi',
      direction: direction,
      successValue: higher ? 3 : 1,
      stopValue: higher ? 1 : 3,
      deadline: _nextWeek,
    );
  }

  /// Saati bir saat ilerletip sonucu depo üzerinden yazar.
  Future<Experiment> recordResult(
    String experimentId, {
    required double value,
    ResultSource source = ResultSource.real,
    String? ref = 'sentetik-olcum-1',
    DriftExperimentRepository? by,
  }) {
    clock.advance(const Duration(hours: 1));
    return (by ?? repo).recordResult(
      experimentId: experimentId,
      value: value,
      source: source,
      ref: ref,
    );
  }

  /// P1'in durumu: `go` fikir `i1`, `higher_is_better` deney (başarı 3),
  /// `real`, ref'li, 5 değerli sonuç ve `ev1` (`manual`, `supports`,
  /// `medium`, t0'da gözlenmiş). Saat karar için bir saat ilerler.
  /// [value], [source], [ref] ve [direction] tek değişkeni değiştirmek içindir.
  Future<Experiment> baseGo({
    Direction direction = Direction.higherIsBetter,
    double? value,
    ResultSource source = ResultSource.real,
    String? ref = 'sentetik-olcum-1',
    bool withEvidence = true,
  }) async {
    await insertIdea('i1');
    if (withEvidence) await insertEvidence('ev1');
    final e = await addExperiment(direction: direction);
    await recordResult(
      e.id,
      value: value ?? (direction == Direction.higherIsBetter ? 5 : 0),
      source: source,
      ref: ref,
    );
    clock.advance(const Duration(hours: 1));
    return e;
  }

  /// Ham SQL ile karar satırı; normal uygulama bağlantısında. [verb]
  /// `INSERT`, `INSERT OR REPLACE` ya da `INSERT OR IGNORE`.
  Future<void> sqlDecision({
    required String experimentId,
    String id = 'sql-d1',
    String owner = local,
    String decision = 'go',
    String rationale = 'Sentetik gerekçe',
    String? evidenceId = 'ev1',
    String? pivotHypothesisId,
    int? decidedAtMs,
    String verb = 'INSERT',
  }) => db.customStatement(
    '$verb INTO experiment_decisions (id, owner_id, experiment_id, decision, '
    'rationale, evidence_id, pivot_hypothesis_id, decided_at) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
    [
      id,
      owner,
      experimentId,
      decision,
      rationale,
      evidenceId,
      pivotHypothesisId,
      decidedAtMs ?? nowMs,
    ],
  );

  /// Bütün ilgili tabloların sıralı anlık görüntüsü.
  Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
    for (final t in snapshotTables)
      t: [
        for (final r
            in await db
                .customSelect(
                  'SELECT * FROM $t ORDER BY ${t == 'events' ? 'rowid' : 'id'}',
                )
                .get())
          r.data,
      ],
  };

  /// [run] [matcher] ile düşer; anlık görüntü (karar, olay, fikir, deney,
  /// kanıt) önce ve sonra aynı.
  Future<void> rejects(Future<Object?> Function() run, Matcher matcher) async {
    final before = await snapshot();
    await expectLater(run(), throwsA(matcher));
    expect(await snapshot(), before);
  }

  /// `experiment_decisions` satır sayısı.
  Future<int> decisionCount() async =>
      (await db
              .customSelect('SELECT count(*) AS n FROM experiment_decisions')
              .getSingle())
          .read<int>('n');
}

/// Hata metni [parts]'tan birini içerir (SQLite tetikleyici ya da kısıt adı).
Matcher sqlError(List<String> parts) => predicate<Object>(
  (e) => parts.any('$e'.contains),
  'SQL hatası: ${parts.join(' | ')}',
);
