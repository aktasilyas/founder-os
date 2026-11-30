import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/team/http_team_gateway.dart';
import 'package:founder_os/domain/team/bridge_settings.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/digest_fixture.dart';
import '../../support/team_fixture.dart';
import '../../support/team_k5_fixture.dart';

class _MemoryStore implements BridgeSettingsStore {
  _MemoryStore([this.settings]);
  BridgeSettings? settings;
  String? address;

  @override
  Future<BridgeSettings?> read() async => settings;
  @override
  Future<String?> readAddress() async => address ?? settings?.baseUrl;
  @override
  Future<void> saveAddress(String baseUrl) async {}
  @override
  Future<void> saveToken(String token) async {}
  @override
  Future<void> clearToken() async {}
}

const _base = 'http://bridge.test:5080';
const _settings = BridgeSettings(baseUrl: _base, token: 'sir');

String _sse(int id, {String text = 'olay'}) =>
    'id: $id\nevent: status\ndata: ${jsonEncode(eventJson(globalId: id, seq: id, text: text))}\n\n';

http.StreamedResponse _stream(Stream<List<int>> body, {int status = 200}) =>
    http.StreamedResponse(
      body,
      status,
      headers: {'content-type': 'text/event-stream'},
    );

void main() {
  late List<http.BaseRequest> requests;
  late List<String> bodies;

  HttpTeamGateway build(
    Future<http.Response> Function(http.Request) handler, {
    BridgeSettings? settings = _settings,
  }) {
    requests = [];
    bodies = [];
    return HttpTeamGateway(
      MockClient((r) async {
        requests.add(r);
        bodies.add(r.body);
        return handler(r);
      }),
      _MemoryStore(settings),
      sleep: (_) async {},
    );
  }

  http.Response json(Object? body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  Future<TeamFailure> failureOf(Future<Object?> Function() call) async {
    try {
      await call();
    } on TeamException catch (e) {
      return e.failure;
    }
    fail('TeamException bekleniyordu');
  }

  group('istekler', () {
    test('listProjects: GET /api/projects, Bearer başlığı', () async {
      final g = build((_) async => json([projectSummaryJson()]));
      final list = await g.listProjects();
      expect(list.single.id, 'not-defteri');
      expect(requests.single.method, 'GET');
      expect(requests.single.url.toString(), '$_base/api/projects');
      expect(requests.single.headers['Authorization'], 'Bearer sir');
    });

    test('getProject: GET /api/projects/{id}', () async {
      final g = build((_) async => json(projectDetailJson()));
      final p = await g.getProject('not-defteri');
      expect(p.jobs, hasLength(2));
      expect(requests.single.url.path, '/api/projects/not-defteri');
    });

    test(
      'createProject: POST gövdesi; overrideReason yoksa alan gitmez',
      () async {
        final g = build((_) async => json(projectDetailJson(), 201));
        await g.createProject(id: 'x-1', name: 'Ad', idea: 'Fikir');
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/api/projects');
        expect(requests.single.headers['Authorization'], 'Bearer sir');
        expect(
          requests.single.headers['Content-Type'],
          contains('application/json'),
        );
        final body = jsonDecode(bodies.single) as Map<String, Object?>;
        expect(body, {'id': 'x-1', 'name': 'Ad', 'idea': 'Fikir'});
        expect(body.containsKey('overrideReason'), isFalse);
      },
    );

    test('createProject: overrideReason verilirse gider', () async {
      final g = build((_) async => json(projectDetailJson(), 201));
      await g.createProject(
        id: 'x-1',
        name: 'Ad',
        idea: 'Fikir',
        overrideReason: 'acil',
      );
      final body = jsonDecode(bodies.single) as Map<String, Object?>;
      expect(body['overrideReason'], 'acil');
    });

    test(
      'createProject: sourceIdeaId doluysa gider, yoksa alan gitmez',
      () async {
        final g = build((_) async => json(projectDetailJson(), 201));
        await g.createProject(
          id: 'x-1',
          name: 'Ad',
          idea: 'Fikir',
          sourceIdeaId: 'fikir-1',
        );
        await g.createProject(id: 'x-2', name: 'Ad', idea: 'Fikir');
        final first = jsonDecode(bodies[0]) as Map<String, Object?>;
        final second = jsonDecode(bodies[1]) as Map<String, Object?>;
        expect(first['sourceIdeaId'], 'fikir-1');
        expect(second.containsKey('sourceIdeaId'), isFalse);
      },
    );

    test('decide: onay notsuz, ret notlu', () async {
      final g = build((_) async => json({}));
      await g.decide('j1', approve: true);
      await g.decide('j1', approve: false, note: 'olmaz');
      expect(requests[0].method, 'POST');
      expect(requests[0].url.path, '/api/jobs/j1/decision');
      expect(jsonDecode(bodies[0]), {'approve': true});
      expect(jsonDecode(bodies[1]), {'approve': false, 'note': 'olmaz'});
    });

    test('retry ve cancel', () async {
      final g = build((_) async => json({}, 201));
      await g.retry('j1');
      await g.cancel('j2');
      expect(requests[0].method, 'POST');
      expect(requests[0].url.path, '/api/jobs/j1/retry');
      expect(requests[1].method, 'POST');
      expect(requests[1].url.path, '/api/jobs/j2/cancel');
    });

    group('retry notu (MA-2)', () {
      test('not yoksa gövdesiz istek; yeni iş döner', () async {
        final g = build(
          (_) async =>
              json(jobJson(id: 'j2', stage: 'verify', status: 'queued'), 201),
        );
        final job = await g.retry('j1');
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/api/jobs/j1/retry');
        expect(bodies.single, isEmpty);
        expect(requests.single.headers.containsKey('Content-Type'), isFalse);
        expect(job?.id, 'j2');
        expect(job?.stage, TeamStage.verify);
      });

      test('boş ya da boşluk not gövdesiz gider', () async {
        final g = build((_) async => json(jobJson(), 201));
        await g.retry('j1', note: '');
        await g.retry('j1', note: '   ');
        expect(bodies, ['', '']);
      });

      test('notlu istek JSON gövde taşır (kırpılmış)', () async {
        final g = build(
          (_) async =>
              json(jobJson(id: 'j3', stage: 'develop', status: 'queued'), 201),
        );
        final job = await g.retry('j1', note: '  testi düzelt  ');
        expect(
          requests.single.headers['Content-Type'],
          contains('application/json'),
        );
        expect(jsonDecode(bodies.single), {'note': 'testi düzelt'});
        expect(job?.stage, TeamStage.develop);
      });

      test('201 ve çözülemeyen gövde başarıdır (null)', () async {
        final g = build((_) async => http.Response('', 201));
        expect(await g.retry('j1', note: 'x'), isNull);
      });

      test('409 metni Rejected olarak gelir; yinelenmez', () async {
        const text =
            'Proje klasörü bulunamadı ya da git deposu değil; '
            'bilgisayardan bakılmalı.';
        final g = build((_) async => json({'error': text}, 409));
        final f = await failureOf(() => g.retry('j1', note: 'n'));
        expect(f, isA<Rejected>());
        expect((f as Rejected).message, text);
        expect(requests, hasLength(1));
      });

      test('400 (uzun not) metni Rejected olarak gelir', () async {
        final g = build(
          (_) async =>
              json({'error': 'Not en çok 2000 karakter olabilir.'}, 400),
        );
        final f = await failureOf(() => g.retry('j1', note: 'n'));
        expect((f as Rejected).message, 'Not en çok 2000 karakter olabilir.');
      });
    });

    test('archiveProject: DELETE, 204', () async {
      final g = build((_) async => http.Response('', 204));
      await g.archiveProject('p1');
      expect(requests.single.method, 'DELETE');
      expect(requests.single.url.path, '/api/projects/p1');
    });

    group('hedef uçları', () {
      Map<String, Object?> goalJson({String id = 'g1', int? archivedAt}) => {
        'id': id,
        'title': 'Hedef',
        'horizon': 'week',
        'createdAt': 1764460800000,
        'archivedAt': archivedAt,
      };

      test('listGoals: GET /api/goals, belirteç, çözülmüş liste', () async {
        final g = build(
          (_) async => json({
            'goals': [goalJson(), goalJson(id: 'g2')],
          }),
        );
        final goals = await g.listGoals();
        expect(goals!.map((x) => x.id), ['g1', 'g2']);
        expect(goals.first.horizon, GoalHorizon.week);
        expect(requests.single.method, 'GET');
        expect(requests.single.url.toString(), '$_base/api/goals');
        expect(requests.single.headers['Authorization'], 'Bearer sir');
      });

      test('listGoals: 404 (eski köprü) null, gövdeden bağımsız', () async {
        for (final body in ['', 'Not Found', '{"error":"Yok."}']) {
          final g = build((_) async => http.Response(body, 404));
          expect(await g.listGoals(), isNull);
        }
      });

      test('listGoals: bozuk gövde Unexpected(format)', () async {
        final g = build((_) async => json({'goals': 'x'}));
        final f = await failureOf(g.listGoals);
        expect(f, isA<Unexpected>().having((u) => u.code, 'code', 'format'));
      });

      test('listGoals: 401 Unauthorized, ayarsız NotConfigured', () async {
        final g = build((_) async => json({}, 401));
        expect(await failureOf(g.listGoals), isA<Unauthorized>());
        final none = build((_) async => json({}), settings: null);
        expect(await failureOf(none.listGoals), isA<NotConfigured>());
        expect(requests, isEmpty);
      });

      test('getDigest: GET /api/digest, belirteç, çözülmüş özet', () async {
        final g = build((_) async => json(digestJson()));
        final d = await g.getDigest();
        expect(d!.done, 3);
        expect(d.lines, ['3 iş bitti.', '1 iş kararını bekliyor.']);
        expect(requests.single.method, 'GET');
        expect(requests.single.url.toString(), '$_base/api/digest');
        expect(requests.single.headers['Authorization'], 'Bearer sir');
      });

      test('getDigest: 404 (eski köprü) null, gövdeden bağımsız', () async {
        for (final body in ['', 'Not Found', '{"error":"Yok."}']) {
          final g = build((_) async => http.Response(body, 404));
          expect(await g.getDigest(), isNull);
        }
      });

      test('getDigest: bozuk gövde Unexpected(format)', () async {
        for (final body in [
          digestJson(done: -1),
          digestJson(lines: List.filled(6, 'x')),
          digestJson(goals: null),
        ]) {
          final g = build((_) async => json(body));
          final f = await failureOf(g.getDigest);
          expect(f, isA<Unexpected>().having((u) => u.code, 'code', 'format'));
        }
      });

      test('getDigest: 401 Unauthorized, 500 Unexpected, ayarsız', () async {
        final g = build((_) async => json({}, 401));
        expect(await failureOf(g.getDigest), isA<Unauthorized>());
        final e = build((_) async => json({}, 500));
        expect(
          await failureOf(e.getDigest),
          isA<Unexpected>().having((u) => u.code, 'code', '500'),
        );
        final none = build((_) async => json({}), settings: null);
        expect(await failureOf(none.getDigest), isA<NotConfigured>());
        expect(requests, isEmpty);
      });

      test('addGoal: POST /api/goals, gövde başlık ve ufuk adı', () async {
        final g = build((_) async => json(goalJson(), 201));
        final goal = await g.addGoal(
          title: 'Hedef',
          horizon: GoalHorizon.quarter,
        );
        expect(goal.id, 'g1');
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/api/goals');
        expect(requests.single.headers['Authorization'], 'Bearer sir');
        expect(
          requests.single.headers['Content-Type'],
          contains('application/json'),
        );
        expect(jsonDecode(bodies.single), {
          'title': 'Hedef',
          'horizon': 'quarter',
        });
      });

      test('addGoal: 409 ve 400 iletisi aynen Rejected; yinelenmez', () async {
        for (final (code, message) in [
          (409, 'Bu ufukta en çok 3 etkin hedef olabilir.'),
          (400, 'Başlık 1-120 karakter olmalı.'),
        ]) {
          final g = build((_) async => json({'error': message}, code));
          final f = await failureOf(
            () => g.addGoal(title: 'x', horizon: GoalHorizon.day),
          );
          expect(f, isA<Rejected>().having((r) => r.message, 'm', message));
          expect(requests, hasLength(1));
        }
      });

      test('addGoal: 404 olağan hata eşlemesinden geçer', () async {
        final g = build((_) async => http.Response('', 404));
        final f = await failureOf(
          () => g.addGoal(title: 'x', horizon: GoalHorizon.day),
        );
        expect(f, isA<Unexpected>().having((u) => u.code, 'code', '404'));
      });

      test('archiveGoal: POST /api/goals/{id}/archive, gövdesiz', () async {
        final g = build((_) async => json(goalJson(archivedAt: 1)));
        await g.archiveGoal('a b');
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/api/goals/a%20b/archive');
        expect(requests.single.headers['Authorization'], 'Bearer sir');
        expect(bodies.single, isEmpty);
      });

      test('archiveGoal: 404 iletisi Rejected', () async {
        final g = build((_) async => json({'error': 'Hedef yok.'}, 404));
        final f = await failureOf(() => g.archiveGoal('g9'));
        expect(f, isA<Rejected>());
      });
    });

    group('yol haritası uçları', () {
      test('dropFeature: DELETE /features/{seq}, 204, belirteç', () async {
        final g = build((_) async => http.Response('', 204));
        await g.dropFeature('p 1', 3);
        expect(requests.single.method, 'DELETE');
        expect(requests.single.url.path, '/api/projects/p%201/features/3');
        expect(requests.single.headers['Authorization'], 'Bearer sir');
        expect(bodies.single, isEmpty);
      });

      test('addRequest: POST gövdesi ve 201 madde', () async {
        final g = build(
          (_) async => json(
            featureJson(seq: 5, kind: 'request', title: 'Karanlık tema'),
            201,
          ),
        );
        final f = await g.addRequest('p1', 'Karanlık tema olsun');
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/api/projects/p1/requests');
        expect(requests.single.headers['Authorization'], 'Bearer sir');
        expect(jsonDecode(bodies.single), {'text': 'Karanlık tema olsun'});
        expect(f!.seq, 5);
        expect(f.title, 'Karanlık tema');
      });

      test('addRequest: refSeq ve overrideReason gider', () async {
        final g = build((_) async => json(featureJson(seq: 6), 201));
        await g.addRequest('p1', 'x', refSeq: 2, overrideReason: 'acil');
        expect(jsonDecode(bodies.single), {
          'text': 'x',
          'refSeq': 2,
          'overrideReason': 'acil',
        });
      });

      test('addRequest: 201 ve çözülemeyen gövde başarıdır (null)', () async {
        for (final body in [
          jsonEncode({'kind': 'request'}),
          '{bozuk',
          '',
        ]) {
          final g = build((_) async => http.Response(body, 201));
          expect(await g.addRequest('p1', 'x'), isNull);
          expect(requests, hasLength(1));
        }
      });

      test('400, 404, 409: error metni yoksa Unexpected(kod)', () async {
        for (final (code, body) in [
          (400, '{}'),
          (404, 'düz metin'),
          (409, jsonEncode({'message': 'x'})),
        ]) {
          final g = build((_) async => http.Response(body, code));
          final f = await failureOf(() => g.addRequest('p1', 'x'));
          expect(f, isA<Unexpected>(), reason: '$code');
          expect((f as Unexpected).code, '$code');
        }
      });

      test(
        'addRequest: 201 ve geçersiz UTF-8 gövde de başarıdır (R1)',
        () async {
          final g = build(
            (_) async => http.Response.bytes([0xC3, 0x28, 0xFF], 201),
          );
          expect(await g.addRequest('p1', 'x'), isNull);
          expect(requests, hasLength(1));
        },
      );

      test('boş error metni Unexpected (R1)', () async {
        for (final code in [400, 404, 409]) {
          final g = build((_) async => json({'error': '  '}, code));
          final f = await failureOf(() => g.addRequest('p1', 'x'));
          expect(f, isA<Unexpected>(), reason: '$code');
        }
      });

      test('rule taşıyan gövde error yoksa da Rejected', () async {
        final g = build(
          (_) async => json({'rule': 'activeProjects', 'active': []}, 409),
        );
        final f = await failureOf(() => g.addRequest('p1', 'x'));
        expect(f, isA<Rejected>());
        expect((f as Rejected).rule, 'activeProjects');
      });

      test('revise: karar ucuna action ve not gider', () async {
        final g = build((_) async => json({}));
        await g.revise('j1', note: 'başlığı düzelt');
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/api/jobs/j1/decision');
        expect(jsonDecode(bodies.single), {
          'action': 'revise',
          'note': 'başlığı düzelt',
        });
      });

      test('404 ve 409 metinleri aynen taşınır', () async {
        for (final (status, text) in [
          (404, 'Madde bulunamadı.'),
          (409, 'Yol haritası henüz onaylanmadı.'),
          (409, 'Başlamış iş yol haritasından çıkarılamaz.'),
        ]) {
          final g = build((_) async => json({'error': text}, status));
          final f = await failureOf(() => g.dropFeature('p1', 1));
          expect(f, isA<Rejected>());
          expect((f as Rejected).message, text);
          final f2 = await failureOf(() => g.addRequest('p1', 'x'));
          expect((f2 as Rejected).message, text);
          final f3 = await failureOf(() => g.revise('j1', note: 'n'));
          expect((f3 as Rejected).message, text);
        }
      });

      test(
        '409 activeProjects kuralı ve adlar taşınır; yeniden denenmez',
        () async {
          final g = build(
            (_) async => json({
              'error': 'Sınır doldu.',
              'rule': 'activeProjects',
              'active': [
                {'name': 'A'},
                {'name': 'B'},
              ],
            }, 409),
          );
          final f = await failureOf(() => g.addRequest('p1', 'x'));
          expect((f as Rejected).rule, 'activeProjects');
          expect(f.activeNames, ['A', 'B']);
          expect(requests, hasLength(1));
        },
      );
    });

    test('health: belirteçsiz GET /api/health; ulaşılamazsa false', () async {
      final g = build((_) async => json({'status': 'ok'}));
      expect(await g.health(), isTrue);
      expect(requests.single.url.path, '/api/health');
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
      final down = build((_) async => throw const SocketException('x'));
      expect(await down.health(), isFalse);
      final noAddress = build((_) async => json({}), settings: null);
      expect(await noAddress.health(), isFalse);
    });

    test(
      'activeProjectLimit: sağlık yanıtındaki sayı; belirteçsiz GET',
      () async {
        final g = build(
          (_) async => json({'status': 'ok', 'activeProjectLimit': 3}),
        );
        expect(await g.activeProjectLimit(), 3);
        expect(requests.single.url.path, '/api/health');
        expect(requests.single.headers.containsKey('Authorization'), isFalse);
      },
    );

    test(
      'activeProjectLimit: eski köprü, bozuk sayı ya da hata null',
      () async {
        final old = build((_) async => json({'status': 'ok'}));
        expect(await old.activeProjectLimit(), isNull);
        final bad = build((_) async => json({'activeProjectLimit': 'iki'}));
        expect(await bad.activeProjectLimit(), isNull);
        final zero = build((_) async => json({'activeProjectLimit': 0}));
        expect(await zero.activeProjectLimit(), isNull);
        final down = build((_) async => throw const SocketException('x'));
        expect(await down.activeProjectLimit(), isNull);
        final noAddress = build((_) async => json({}), settings: null);
        expect(await noAddress.activeProjectLimit(), isNull);
        final failing = build((_) async => json({'error': 'x'}, 500));
        expect(await failing.activeProjectLimit(), isNull);
      },
    );

    test(
      'pair: verilen adrese, Authorization olmadan, belirteci döner',
      () async {
        final g = build((_) async => json({'token': 'yeni'}), settings: null);
        final token = await g.pair('http://baska.test:9/', '123456');
        expect(token, 'yeni');
        expect(requests.single.method, 'POST');
        expect(requests.single.url.toString(), 'http://baska.test:9/api/pair');
        expect(requests.single.headers.containsKey('Authorization'), isFalse);
        expect(jsonDecode(bodies.single), {'code': '123456'});
      },
    );

    test('pair: yanlış kod 403 -> Rejected', () async {
      final g = build(
        (_) async => json({'error': 'Kod yanlış ya da süresi dolmuş.'}, 403),
        settings: null,
      );
      final f = await failureOf(() => g.pair(_base, '000000'));
      expect(f, isA<Rejected>());
      expect((f as Rejected).message, 'Kod yanlış ya da süresi dolmuş.');
    });
  });

  group('arşiv listesi (ARSIV-1)', () {
    test('GET /api/projects?archived=true, Bearer başlığı', () async {
      final g = build((_) async => json([]));
      await g.listArchivedProjects();
      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '/api/projects');
      expect(requests.single.url.queryParameters, {'archived': 'true'});
      expect(requests.single.headers['Authorization'], 'Bearer sir');
    });

    test('archivedAt ve evre çözülür', () async {
      final g = build(
        (_) async => json([
          projectSummaryJson(
            phase: 'merged',
            stage: 'merge',
            gate: null,
            archivedAt: '2026-11-29T10:00:00+00:00',
          ),
        ]),
      );
      final p = (await g.listArchivedProjects()).single;
      expect(p.archivedAt, DateTime.utc(2026, 11, 29, 10));
      expect(p.phase, TeamPhase.merged);
      expect(p.stage, TeamStage.merge);
    });

    test('köprünün sırası korunur (arşiv tarihine göre sıralanmaz)', () async {
      final g = build(
        (_) async => json([
          projectSummaryJson(
            id: 'eski-arsiv',
            archivedAt: '2026-11-27T10:00:00+00:00',
          ),
          projectSummaryJson(
            id: 'yeni-arsiv',
            archivedAt: '2026-11-29T10:00:00+00:00',
          ),
        ]),
      );
      final list = await g.listArchivedProjects();
      expect(list.map((p) => p.id), ['eski-arsiv', 'yeni-arsiv']);
    });

    test('boş liste', () async {
      final g = build((_) async => json([]));
      expect(await g.listArchivedProjects(), isEmpty);
    });

    test('archivedAt boş -> null, çökmez', () async {
      final g = build((_) async => json([projectSummaryJson()]));
      expect((await g.listArchivedProjects()).single.archivedAt, isNull);
    });

    test('hata listProjects ile aynı eşlenir', () async {
      final g = build((_) async => json({}, 401));
      expect(await failureOf(g.listArchivedProjects), isA<Unauthorized>());
      final g2 = build((_) async => json([]), settings: null);
      expect(await failureOf(g2.listArchivedProjects), isA<NotConfigured>());
      final g3 = build((_) async => throw const SocketException('yok'));
      expect(await failureOf(g3.listArchivedProjects), isA<Unreachable>());
    });
  });

  group('hata eşlemesi', () {
    test('ayar yok -> NotConfigured, istek atılmaz', () async {
      final g = build((_) async => json([]), settings: null);
      expect(await failureOf(g.listProjects), isA<NotConfigured>());
      expect(requests, isEmpty);
    });

    test('SocketException -> Unreachable', () async {
      final g = build((_) async => throw const SocketException('yok'));
      expect(await failureOf(g.listProjects), isA<Unreachable>());
    });

    test('http.ClientException -> Unreachable', () async {
      final g = build((_) async => throw http.ClientException('koptu'));
      expect(await failureOf(g.listProjects), isA<Unreachable>());
    });

    test('zaman aşımı -> Unreachable', () async {
      requests = [];
      final g = HttpTeamGateway(
        MockClient((_) => Completer<http.Response>().future),
        _MemoryStore(_settings),
        timeout: const Duration(milliseconds: 20),
      );
      expect(await failureOf(g.listProjects), isA<Unreachable>());
    });

    test('401 -> Unauthorized', () async {
      final g = build((_) async => json({'error': 'x'}, 401));
      expect(await failureOf(g.listProjects), isA<Unauthorized>());
    });

    test('400, 404, 409 -> Rejected(ileti)', () async {
      for (final code in [400, 404, 409]) {
        final g = build((_) async => json({'error': 'Hata $code'}, code));
        final f = await failureOf(g.listProjects);
        expect(f, isA<Rejected>());
        expect((f as Rejected).message, 'Hata $code');
        expect(f.rule, isNull);
      }
    });

    test('409 sınır yanıtı: rule ve activeNames', () async {
      final g = build(
        (_) async => json({
          'error': 'En çok 2 aktif proje olabilir.',
          'rule': 'activeProjects',
          'active': [
            {'id': 'a', 'name': 'Birinci'},
            {'id': 'b', 'name': 'İkinci'},
          ],
        }, 409),
      );
      final f = await failureOf(
        () => g.createProject(id: 'c', name: 'C', idea: 'i'),
      );
      expect(f, isA<Rejected>());
      f as Rejected;
      expect(f.rule, 'activeProjects');
      expect(f.activeNames, ['Birinci', 'İkinci']);
    });

    test('409 ideaHasProject: projectId dizeyse Rejected taşır', () async {
      final g = build(
        (_) async => json({
          'error': 'Bu fikirden açılmış bir proje var.',
          'rule': 'ideaHasProject',
          'projectId': 'kalem',
        }, 409),
      );
      final f = await failureOf(
        () => g.createProject(id: 'c', name: 'C', idea: 'i'),
      );
      expect(f, isA<Rejected>());
      f as Rejected;
      expect(f.rule, 'ideaHasProject');
      expect(f.projectId, 'kalem');
      expect(f.message, 'Bu fikirden açılmış bir proje var.');
    });

    test('409: projectId yoksa ya da dize değilse null', () async {
      for (final extra in <Map<String, Object?>>[
        {},
        {'projectId': 7},
        {'projectId': null},
      ]) {
        final g = build(
          (_) async => json({
            'error': 'Bu fikirden açılmış bir proje var.',
            'rule': 'ideaHasProject',
            ...extra,
          }, 409),
        );
        final f = await failureOf(
          () => g.createProject(id: 'c', name: 'C', idea: 'i'),
        );
        expect((f as Rejected).projectId, isNull);
      }
    });

    test('gövdesi JSON olmayan 409 Unexpected("409") (S2)', () async {
      final g = build((_) async => http.Response('düz metin', 409));
      final f = await failureOf(g.listProjects);
      expect(f, isA<Unexpected>());
      expect((f as Unexpected).code, '409');
    });

    test('500 -> Unexpected("500")', () async {
      final g = build((_) async => http.Response('boom', 500));
      final f = await failureOf(g.listProjects);
      expect(f, isA<Unexpected>());
      expect((f as Unexpected).code, '500');
    });

    test('başarılı ama bozuk gövde -> Unexpected, belirteç sızmaz', () async {
      final g = build((_) async => http.Response('{bozuk', 200));
      final f = await failureOf(g.listProjects);
      expect(f, isA<Unexpected>());
      expect(TeamException(f).toString(), isNot(contains('sir')));
    });
  });

  group('projectEvents', () {
    late List<Map<String, String>> headers;
    late List<StreamController<List<int>>> connections;
    late List<Duration> sleeps;

    HttpTeamGateway buildStream(
      StreamController<List<int>> Function(int attempt) connect, {
      int status = 200,
      Future<void> Function(Duration)? sleep,
    }) {
      headers = [];
      connections = [];
      sleeps = [];
      return HttpTeamGateway(
        MockClient.streaming((request, _) async {
          headers.add(request.headers);
          final c = connect(headers.length);
          connections.add(c);
          return _stream(c.stream, status: status);
        }),
        _MemoryStore(_settings),
        backoff: const [Duration(seconds: 2), Duration(seconds: 4)],
        sleep:
            sleep ??
            (d) async {
              sleeps.add(d);
            },
      );
    }

    List<int> bytes(String s) => utf8.encode(s);

    test(
      'kopma sonrası Last-Event-ID ile sürer; 5 olay, yinelemesiz',
      () async {
        final g = buildStream((attempt) {
          final c = StreamController<List<int>>();
          if (attempt == 1) {
            c.add(bytes(': ping\n\n${_sse(1)}${_sse(2)}'));
            c.add(bytes(_sse(3)));
            c.close(); // kopma
          } else {
            // Sunucu 3'ü yeniden gönderse bile yinelenmez.
            c.add(bytes('${_sse(3)}${_sse(4)}'));
            c.add(bytes(_sse(5)));
          }
          return c;
        });
        final events = await g.projectEvents('p1').take(5).toList();
        expect(events.map((e) => e.globalId), [1, 2, 3, 4, 5]);
        expect(headers, hasLength(2));
        expect(headers[0].containsKey('Last-Event-ID'), isFalse);
        expect(headers[1]['Last-Event-ID'], '3');
        expect(headers[0]['Authorization'], 'Bearer sir');
        expect(headers[0]['Accept'], 'text/event-stream');
        expect(sleeps, [const Duration(seconds: 2)]);
      },
    );

    test('onConnected her 200 yanıtında çağrılır (olay gelmese de)', () async {
      var connected = 0;
      final g = buildStream((attempt) {
        final c = StreamController<List<int>>();
        if (attempt == 1) {
          c.close(); // olaysız kopma
        } else {
          c.add(bytes(': ping\n\n'));
        }
        return c;
      });
      final errors = <Object>[];
      final sub = g
          .projectEvents('p1', onConnected: () => connected++)
          .listen((_) {}, onError: errors.add);
      while (headers.length < 2) {
        await Future<void>.delayed(Duration.zero);
      }
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(connected, 2);
    });

    test('afterGlobalId ilk bağlantıda Last-Event-ID olur', () async {
      final g = buildStream((_) {
        final c = StreamController<List<int>>();
        c.add(bytes('${_sse(7)}${_sse(8)}'));
        return c;
      });
      final events = await g
          .projectEvents('p1', afterGlobalId: 7)
          .take(1)
          .toList();
      expect(events.single.globalId, 8);
      expect(headers.single['Last-Event-ID'], '7');
    });

    test(
      'bağlantı hatası yeniden denenir; bekleme aralığı artar, sonda kalır',
      () async {
        var attempts = 0;
        headers = [];
        sleeps = [];
        final g = HttpTeamGateway(
          MockClient.streaming((request, _) async {
            attempts++;
            if (attempts <= 4) throw const SocketException('yok');
            final c = StreamController<List<int>>();
            c.add(bytes(_sse(1)));
            return _stream(c.stream);
          }),
          _MemoryStore(_settings),
          backoff: const [Duration(seconds: 2), Duration(seconds: 4)],
          sleep: (d) async => sleeps.add(d),
        );
        final errors = <Object>[];
        final events = <int>[];
        final done = Completer<void>();
        final sub = g.projectEvents('p1').listen((e) {
          events.add(e.globalId);
          done.complete();
        }, onError: errors.add);
        await done.future;
        await sub.cancel();
        expect(sleeps, [
          const Duration(seconds: 2),
          const Duration(seconds: 4),
          const Duration(seconds: 4),
          const Duration(seconds: 4),
        ]);
        expect(events, [1]);
        expect(errors, hasLength(4));
        expect(
          errors.whereType<TeamException>().map((e) => e.failure),
          everyElement(isA<Unreachable>()),
        );
      },
    );

    test('401: hatayla biter, yeniden denemez', () async {
      final g = buildStream((_) {
        final c = StreamController<List<int>>();
        c.close();
        return c;
      }, status: 401);
      final errors = <Object>[];
      final done = Completer<void>();
      g
          .projectEvents('p1')
          .listen((_) {}, onError: errors.add, onDone: done.complete);
      await done.future;
      expect(headers, hasLength(1));
      expect(sleeps, isEmpty);
      expect((errors.single as TeamException).failure, isA<Unauthorized>());
    });

    test('404 (proje yok): Rejected ile biter, yeniden denemez', () async {
      headers = [];
      sleeps = [];
      final g = HttpTeamGateway(
        MockClient.streaming((request, _) async {
          headers.add(request.headers);
          return http.StreamedResponse(
            Stream.value(utf8.encode('{"error":"Proje bulunamadı."}')),
            404,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        _MemoryStore(_settings),
        sleep: (d) async => sleeps.add(d),
      );
      final errors = <Object>[];
      final done = Completer<void>();
      g
          .projectEvents('p1')
          .listen((_) {}, onError: errors.add, onDone: done.complete);
      await done.future;
      expect(headers, hasLength(1));
      expect(sleeps, isEmpty);
      final failure = (errors.single as TeamException).failure;
      expect(failure, isA<Rejected>());
      expect((failure as Rejected).message, 'Proje bulunamadı.');
    });

    test('bekleme sırasında iptal: bekleyen zamanlayıcı kalmaz', () async {
      // Varsayılan bekleme (sleep verilmedi) iptal edilebilir olmalı: widget
      // testleri bekleyen zamanlayıcıyla düşer.
      final timers = <Timer>[];
      final errors = <Object>[];
      var attempts = 0;
      await runZoned(
        () async {
          final g = HttpTeamGateway(
            MockClient.streaming((_, _) async {
              attempts++;
              throw const SocketException('yok');
            }),
            _MemoryStore(_settings),
          );
          final sub = g.projectEvents('p1').listen((_) {}, onError: errors.add);
          while (errors.isEmpty) {
            await Future<void>.delayed(Duration.zero);
          }
          await Future<void>.delayed(Duration.zero);
          await sub.cancel();
          await Future<void>.delayed(Duration.zero);
        },
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, f) {
            final timer = parent.createTimer(zone, duration, f);
            if (duration > Duration.zero) timers.add(timer);
            return timer;
          },
        ),
      );
      expect(attempts, 1);
      expect(timers, isNotEmpty);
      expect(timers.where((t) => t.isActive), isEmpty);
    });

    test('ayar yok: NotConfigured ile biter', () async {
      final g = HttpTeamGateway(
        MockClient.streaming((_, _) async => fail('istek atılmamalı')),
        _MemoryStore(),
        sleep: (_) async {},
      );
      final errors = <Object>[];
      final done = Completer<void>();
      g
          .projectEvents('p1')
          .listen((_) {}, onError: errors.add, onDone: done.complete);
      await done.future;
      expect((errors.single as TeamException).failure, isA<NotConfigured>());
    });

    test('iptal bağlantıyı kapatır', () async {
      late StreamController<List<int>> c;
      final g = buildStream((_) {
        c = StreamController<List<int>>();
        c.add(bytes(_sse(1)));
        return c;
      });
      final first = Completer<void>();
      final sub = g.projectEvents('p1').listen((_) {
        if (!first.isCompleted) first.complete();
      });
      await first.future;
      expect(c.hasListener, isTrue);
      await sub.cancel();
      await Future<void>.delayed(Duration.zero);
      expect(c.hasListener, isFalse);
      expect(headers, hasLength(1));
    });

    test('bekleme sırasında iptal: yeni istek atılmaz', () async {
      final release = Completer<void>();
      final entered = Completer<void>();
      final g = buildStream(
        (_) {
          final c = StreamController<List<int>>();
          c.close();
          return c;
        },
        sleep: (_) {
          if (!entered.isCompleted) entered.complete();
          return release.future;
        },
      );
      final sub = g.projectEvents('p1').listen((_) {});
      await entered.future;
      await sub.cancel();
      release.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(headers, hasLength(1));
    });

    test('bozuk olay verisi atlanır, akış sürer', () async {
      final g = buildStream((_) {
        final c = StreamController<List<int>>();
        c.add(bytes('id: 1\nevent: status\ndata: {bozuk\n\n${_sse(2)}'));
        return c;
      });
      final events = await g.projectEvents('p1').take(1).toList();
      expect(events.single.globalId, 2);
    });

    test(
      'Türkçe metin çok baytlı karakter sınırında bölünse de çözülür',
      () async {
        final all = bytes(_sse(1, text: 'Çiğ Köfte şişmiş'));
        final g = buildStream((_) {
          final c = StreamController<List<int>>();
          for (final b in all) {
            c.add([b]);
          }
          return c;
        });
        final events = await g.projectEvents('p1').take(1).toList();
        expect(events.single.text, 'Çiğ Köfte şişmiş');
        expect(events.single.stage, TeamStage.research);
      },
    );
  });
}
