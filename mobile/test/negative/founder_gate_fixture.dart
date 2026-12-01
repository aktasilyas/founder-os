// K7-T1 fikstürü: kurucu kapılarının negatif testleri için sentetik dünya.
// B3 fikstürünü (`go_gate_fixture.dart`: sekiz tablolu anlık görüntü,
// `rejects`) olduğu gibi kullanır; üstüne fikir, araştırma dosyası ve kanıt
// depolarını (gerçek üreticiler) kurar. Ürün koduna dokunmaz. Mock yalnız
// test verisidir; gerçek kanıt ya da ticari GO sayılmaz.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/evidence/drift_evidence_repository.dart';
import 'package:founder_os/data/ideas/drift_idea_repository.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

import '../support/brief_fixture.dart';
import 'go_gate_fixture.dart';

export 'go_gate_fixture.dart' show local, other, t0;

/// K4 bekleme süresi (havuzdan araştırmaya en az 24 saat).
const cooldown = Duration(hours: 24);

/// Ajanın kendi adına yazabildiği tek olay türü (`DriftBriefRepository.submit`).
const agentEventTypes = {'brief.submitted'};

/// Karar, aşma, yeniden açma, kabul ve kanıt olayları: yalnız kullanıcı.
const userOnlyEventTypes = {
  'research.started',
  'idea.decided',
  'idea.reopened',
  'limit.overridden',
  'brief.accepted',
  'brief.rejected',
  'idea_evidence.added',
  'idea_evidence.imported',
};

/// Bir test için kurulan dünya: B3 fikstürünün veritabanı ve saati üstünde
/// iki sahibin fikir, dosya ve kanıt depoları.
final class FounderGateFixture {
  FounderGateFixture._(this.go);

  /// B3 fikstürü: `snapshot`, `rejects`, sabit saat, `other` kullanıcısı.
  final GoGateFixture go;

  AppDatabase get db => go.db;

  late final DriftIdeaRepository ideas = DriftIdeaRepository(
    db,
    userId: local,
    clock: go.clock,
    newId: _ids('i'),
  );
  late final DriftIdeaRepository otherIdeas = DriftIdeaRepository(
    db,
    userId: other,
    clock: go.clock,
    newId: _ids('oi'),
  );
  late final DriftBriefRepository briefs = DriftBriefRepository(
    db,
    userId: local,
    clock: go.clock,
    newId: _ids('s'),
  );
  late final DriftEvidenceRepository evidence = DriftEvidenceRepository(
    db,
    userId: local,
    clock: go.clock,
    newId: _ids('ev'),
  );

  static Future<FounderGateFixture> open() async =>
      FounderGateFixture._(await GoGateFixture.open());

  Future<void> close() => go.close();

  static String Function() _ids(String prefix) {
    var n = 0;
    return () => '$prefix${++n}';
  }

  /// Saati [d] kadar ilerletir.
  void advance([Duration d = const Duration(hours: 1)]) => go.clock.advance(d);

  /// Kullanıcı eylemleriyle havuza alınmış fikir (`capture`).
  Future<String> pooledIdea({
    String title = 'Sentetik fikir',
    bool mine = true,
  }) async {
    final repo = mine ? ideas : otherIdeas;
    return (await repo.capture(title: title, importance: Importance.high)).id;
  }

  /// Kullanıcı eylemleriyle araştırmaya alınmış fikir: `capture`, 24 saat,
  /// `startResearch`.
  Future<String> researchingIdea({
    String title = 'Sentetik fikir',
    bool mine = true,
  }) async {
    final repo = mine ? ideas : otherIdeas;
    final id = (await repo.capture(
      title: title,
      importance: Importance.high,
    )).id;
    advance(cooldown);
    await repo.startResearch(id);
    advance();
    return id;
  }

  /// Ajanın gönderdiği dosya (yalnız `submit`; yol: pano).
  Future<SubmitResult> agentSubmit(Object? json) =>
      briefs.submit(json, via: ImportVia.clipboard);

  /// Geçerli dosyayı gönderir ve öneri kimliğini döner.
  Future<String> submitValid(
    String ideaId, {
    Map<String, Object?>? json,
  }) async {
    final r = await agentSubmit(json ?? briefWithSignals(ideaId));
    expect(r, isA<Submitted>(), reason: '$r');
    return (r as Submitted).suggestionId;
  }

  /// Fikrin durumu ve karar satırı sayısı.
  Future<IdeaStatus> statusOf(String ideaId) async {
    final row = await db
        .customSelect(
          'SELECT status FROM ideas WHERE id = ?',
          variables: [Variable.withString(ideaId)],
        )
        .getSingle();
    return IdeaStatus.fromDb(row.read<String>('status'));
  }

  Future<int> count(String table, [String where = '1']) async =>
      (await db
              .customSelect('SELECT count(*) AS n FROM $table WHERE $where')
              .getSingle())
          .read<int>('n');

  /// Olaylar eklenme sırasıyla: (aktör, tür).
  Future<List<(String, String)>> events() async => [
    for (final r
        in await db
            .customSelect('SELECT actor, type FROM events ORDER BY rowid')
            .get())
      (r.read<String>('actor'), r.read<String>('type')),
  ];

  /// K7 değişmezi: `agent` yalnız `brief.submitted`; karar, aşma, yeniden
  /// açma, kabul ve kanıt olaylarının hepsi `user`.
  Future<void> expectActorInvariant() async {
    for (final (actor, type) in await events()) {
      if (actor == 'agent') {
        expect(agentEventTypes, contains(type), reason: 'agent → $type');
      }
      if (userOnlyEventTypes.contains(type)) {
        expect(actor, 'user', reason: type);
      }
    }
  }
}

/// İki talep sinyali taşıyan geçerli dosya: kabul edilip içe alınınca iki
/// destekleyen `brief` kanıtı olur.
Map<String, Object?> briefWithSignals(
  String ideaId, {
  Map<String, Object?> over = const {},
}) => briefJson(
  ideaId,
  over: {
    'demandSignals': [
      {
        'sourceUrl': 'https://forum.example.com/t/1',
        'accessedAt': '2026-11-24',
        'claim': 'Ekipler açık fiyat istiyor',
        'strength': 'strong',
      },
      {
        'sourceUrl': 'https://forum.example.com/t/2',
        'accessedAt': '2026-11-24',
        'claim': 'Forumda haftada on soru',
        'strength': 'medium',
      },
    ],
    ...over,
  },
);
