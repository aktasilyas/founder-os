import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/daily_plan.dart';
import 'package:founder_os/domain/team/decision_queue.dart';
import 'package:founder_os/domain/team/digest.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/office_state.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/today/today_notifier.dart';

import '../../support/digest_fixture.dart';
import '../../support/fake_team.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

void main() {
  late FakeTeamGateway team;
  late ProviderContainer container;
  late ProviderSubscription<TodayState> sub;

  TodayState read() => container.read(todayProvider);
  TodayNotifier notifier() => container.read(todayProvider.notifier);

  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> open() async {
    container = ProviderContainer(
      overrides: [teamGatewayProvider.overrideWithValue(team)],
    );
    sub = container.listen(todayProvider, (_, _) {});
    notifier().setVisible(true);
    await settle();
  }

  TeamProject working(String id, {String name = 'Not Defteri'}) => project(
    id: id,
    name: name,
    jobs: [
      job('$id-r', TeamStage.research, TeamJobStatus.done, projectId: id),
      job('$id-d', TeamStage.develop, TeamJobStatus.running, projectId: id),
    ],
  );

  setUp(() {
    team = FakeTeamGateway();
    team.projects = [summary('a', name: 'A')];
    team.details['a'] = working('a', name: 'A');
  });

  tearDown(() {
    sub.close();
    container.dispose();
  });

  test(
    'görünürken listeyi okur, odak projeyi seçer ve akışına abone olur',
    () async {
      team.history.add(
        event(
          5,
          jobId: 'a-d',
          agent: 'gelistirici',
          stage: TeamStage.develop,
          text: 'Bash: flutter test',
        ),
      );
      await open();
      expect(read().projects?.map((p) => p.id), ['a']);
      expect(read().focusId, 'a');
      expect(read().focus?.id, 'a');
      expect(team.streamCalls, [('a', 0)]);
      expect(team.openStreams, 1);
      expect(read().events.map((e) => e.globalId), [5]);
      final office = read().office;
      expect(office.mood, OfficeMood.agentWorking);
      expect(office.activeRole, 'gelistirici');
    },
  );

  test('görünür olmadan istek atılmaz', () async {
    container = ProviderContainer(
      overrides: [teamGatewayProvider.overrideWithValue(team)],
    );
    sub = container.listen(todayProvider, (_, _) {});
    await settle();
    expect(team.listCalls, 0);
    expect(team.streamCalls, isEmpty);
    expect(read().loaded, isFalse);
  });

  test('odak değişince eski akış kapanır; açık akış 1’i geçmez', () async {
    await open();
    expect(team.streamCalls, [('a', 0)]);

    team.projects = [
      summary('a', name: 'A', phase: TeamPhase.merged),
      summary('b', name: 'B'),
    ];
    team.details['b'] = working('b', name: 'B');
    await notifier().refresh();
    await settle();

    expect(read().focusId, 'b');
    expect(team.streamCalls, [('a', 0), ('b', 0)]);
    expect(team.openStreams, 1);
    expect(team.maxOpenStreams, 1);
    expect(read().events, isEmpty);
  });

  test('aynı odakta yenileme yeni akış açmaz', () async {
    await open();
    await notifier().refresh();
    await notifier().refresh();
    await settle();
    expect(team.streamCalls, [('a', 0)]);
    expect(team.openStreams, 1);
  });

  test('odak kalmayınca akış kapanır', () async {
    await open();
    team.projects = [summary('a', name: 'A', phase: TeamPhase.merged)];
    await notifier().refresh();
    await settle();
    expect(read().focusId, isNull);
    expect(team.openStreams, 0);
    expect(read().office.mood, OfficeMood.idle);
  });

  test(
    'gizlenince akış kapanır; görünür olunca son olaydan devam eder',
    () async {
      await open();
      team.emit(
        event(7, jobId: 'a-d', agent: 'gelistirici', stage: TeamStage.develop),
      );
      await settle();
      notifier().setVisible(false);
      await settle();
      expect(team.openStreams, 0);
      final calls = team.listCalls;

      notifier().setVisible(true);
      await settle();
      expect(team.listCalls, calls + 1);
      expect(team.streamCalls.last, ('a', 7));
      expect(team.openStreams, 1);
    },
  );

  test(
    'odak projenin olayları eklenir; result olayında yeniden okunur',
    () async {
      await open();
      final calls = team.listCalls;
      team.emit(
        event(8, jobId: 'a-d', agent: 'gelistirici', stage: TeamStage.develop),
      );
      await settle();
      expect(read().events.map((e) => e.globalId), [8]);
      expect(team.listCalls, calls);

      team.emit(
        event(
          9,
          jobId: 'a-d',
          agent: 'gelistirici',
          stage: TeamStage.develop,
          type: TeamEventType.result,
          text: 'Geliştirme bitti',
        ),
      );
      await settle();
      expect(team.listCalls, calls + 1);
    },
  );

  group('kendiliğinden birleştirme', () {
    TeamProject merging() => project(
      id: 'a',
      name: 'A',
      stage: TeamStage.merge,
      jobs: [
        job('a-v', TeamStage.verify, TeamJobStatus.done, projectId: 'a'),
        job('a-m', TeamStage.merge, TeamJobStatus.running, projectId: 'a'),
      ],
    );

    TeamEvent at(
      int id,
      TeamStage stage, {
      String agent = 'kopru',
      TeamEventType type = TeamEventType.tool,
    }) => event(
      id,
      jobId: stage == TeamStage.merge ? 'a-m' : 'a-v',
      agent: agent,
      stage: stage,
      type: type,
      text: 'Birleştirildi',
    );

    test('aynı aşamadaki köprü birleştirme durum olayı yeniden okur', () async {
      team.projects = [summary('a', name: 'A', stage: TeamStage.merge)];
      team.details['a'] = merging();
      await open();
      team.emit(at(10, TeamStage.merge));
      await settle();
      final calls = team.listCalls;

      team.projects = [
        summary(
          'a',
          name: 'A',
          phase: TeamPhase.merged,
          stage: TeamStage.merge,
        ),
      ];
      team.emit(at(11, TeamStage.merge, type: TeamEventType.status));
      await settle();
      expect(team.listCalls, calls + 1);
      expect(read().projects?.single.phase, TeamPhase.merged);
    });

    test(
      'ajanın durum olayı okumaz; başka aşamadaki köprü durum olayı okur',
      () async {
        team.projects = [summary('a', name: 'A', stage: TeamStage.merge)];
        team.details['a'] = merging();
        await open();
        team.emit(at(10, TeamStage.merge));
        await settle();
        final calls = team.listCalls;

        team.emit(
          at(
            11,
            TeamStage.merge,
            agent: 'gelistirici',
            type: TeamEventType.status,
          ),
        );
        await settle();
        expect(team.listCalls, calls);

        // Doğrulama aşamasında: aşama değişimi bir kez okur, köprünün aynı
        // aşamadaki durum olayı da okur (MC-1b).
        team.emit(at(12, TeamStage.verify));
        await settle();
        final afterStage = team.listCalls;
        team.emit(at(13, TeamStage.verify, type: TeamEventType.status));
        await settle();
        expect(team.listCalls, afterStage + 1);
      },
    );
  });

  // MC-1b: köprü bir işin durumunu değiştirdiğinde (iptal dahil) aşama
  // değişmeyebilir; Bugün yoklamayı beklemeden yeniden okur.
  group('köprü iş durum olayı', () {
    TeamEvent sameStage(
      int id, {
      String agent = 'kopru',
      TeamEventType type = TeamEventType.status,
    }) => event(
      id,
      jobId: 'a-d',
      agent: agent,
      stage: TeamStage.develop,
      type: type,
      text: 'Koşu iptal edildi.',
    );

    Future<void> openWithHistory() async {
      team.history.add(
        sameStage(5, agent: 'gelistirici', type: TeamEventType.tool),
      );
      await open();
      expect(read().events.map((e) => e.globalId), [5]);
    }

    test('F1: aynı aşamadaki köprü durum olayı bir kez yeniden okur', () async {
      await openWithHistory();
      final lists = team.listCalls;
      final gets = team.getCalls.length;

      team.emit(sameStage(6));
      await settle();
      expect(team.listCalls, lists + 1);
      expect(team.getCalls.length, gets + 1);
    });

    test('F2: aynı aşamadaki başka ajanın durum olayı okumaz', () async {
      await openWithHistory();
      final lists = team.listCalls;
      final gets = team.getCalls.length;

      team.emit(sameStage(6, agent: 'sef'));
      team.emit(sameStage(7, agent: 'bilinmeyen'));
      await settle();
      expect(read().events.map((e) => e.globalId), [5, 6, 7]);
      expect(team.listCalls, lists);
      expect(team.getCalls.length, gets);
    });

    test('F3: aynı köprü durum olayı iki kez gelirse bir kez okur', () async {
      await openWithHistory();
      final lists = team.listCalls;
      final gets = team.getCalls.length;

      team.emit(sameStage(6));
      team.emit(sameStage(6));
      await settle();
      expect(read().events.map((e) => e.globalId), [5, 6]);
      expect(team.listCalls, lists + 1);
      expect(team.getCalls.length, gets + 1);
    });

    test('F4: odak değiştikten sonra eski abonelikten gelen köprü durum '
        'olayı okumaz', () async {
      final tapped = _TappedGateway();
      tapped.projects = team.projects;
      tapped.details.addAll(team.details);
      team = tapped;
      await open();
      expect(tapped.handlers.keys, ['a']);

      team.projects = [
        summary('a', name: 'A', phase: TeamPhase.merged),
        summary('b', name: 'B'),
      ];
      team.details['b'] = working('b', name: 'B');
      await notifier().refresh();
      await settle();
      expect(read().focusId, 'b');
      final lists = team.listCalls;
      final gets = team.getCalls.length;

      // Eski aboneliğin dinleyicisi, odak `b`'ye geçtikten sonra çağrılır.
      tapped.handlers['a']!(sameStage(9));
      await settle();
      expect(read().events, isEmpty);
      expect(team.listCalls, lists);
      expect(team.getCalls.length, gets);
    });
  });

  test('karar bekleyen projelerin ayrıntısı da okunur', () async {
    team.projects = [
      summary(
        'f',
        name: 'Fatura',
        phase: TeamPhase.awaitingDecision,
        stage: TeamStage.scope,
        gate: 'kapsam',
      ),
      summary('a', name: 'A'),
    ];
    team.details['f'] = scopeGateProject(name: 'Fatura');
    await open();
    expect(read().focusId, 'a');
    expect(read().details.keys, containsAll(['a', 'f']));
  });

  test(
    'düşen projelerin ayrıntısı da okunur, arşivli düşeninki okunmaz',
    () async {
      team.projects = [
        summary(
          'd',
          name: 'Düşen',
          phase: TeamPhase.failed,
          stage: TeamStage.verify,
        ),
        summary('a', name: 'A'),
        TeamProjectSummary(
          id: 'arsiv',
          name: 'Arşiv',
          idea: 'Fikir',
          createdAt: detailBase,
          phase: TeamPhase.failed,
          stage: TeamStage.verify,
          archivedAt: detailBase,
        ),
      ];
      team.details['d'] = failedProject();
      await open();
      expect(read().focusId, 'a');
      expect(read().details.keys, unorderedEquals(['a', 'd']));
      expect(team.getCalls, isNot(contains('arsiv')));
    },
  );

  test(
    'düşen projenin ayrıntısı okunamazsa ekran düşmez, kalem çıkar',
    () async {
      team.projects = [
        summary(
          'd',
          name: 'Düşen',
          phase: TeamPhase.failed,
          stage: TeamStage.verify,
        ),
        summary('a', name: 'A'),
      ];
      await open();
      expect(team.getCalls, contains('d'));
      expect(read().failure, isNull);
      expect(read().focusId, 'a');
      expect(read().details.keys, ['a']);
      final queue = decisionQueue(
        read().liveProjects!,
        read().details,
        detailBase,
      );
      expect(
        [for (final item in queue) (item.project.id, item.kind)],
        [('d', DecisionKind.failed)],
      );
    },
  );

  test('odak dışı çalışan projenin ayrıntısı da okunur, arşivlininki '
      'okunmaz', () async {
    team.projects = [
      summary('a', name: 'A'),
      summary('b', name: 'B'),
      summary('arsiv', name: 'Arşiv', archivedAt: detailBase),
    ];
    team.details['b'] = working('b', name: 'B');
    await open();
    final focus = read().focusId;
    expect(focus, isIn(['a', 'b']));
    expect(read().details.keys, unorderedEquals(['a', 'b']));
    expect(team.getCalls, unorderedEquals(['a', 'b']));
    // Akış yine yalnız odak projenindir.
    expect(team.streamCalls, [(focus, 0)]);
    expect(team.maxOpenStreams, 1);
  });

  test('odak dışı çalışan projenin ayrıntısı okunamazsa liste yüklenir, '
      'kalem ara an olur', () async {
    team.projects = [summary('a', name: 'A'), summary('b', name: 'B')];
    team.details['b'] = working('b', name: 'B');
    await open();
    final other = read().focusId == 'a' ? 'b' : 'a';
    final focus = read().focusId!;
    sub.close();
    container.dispose();

    team = FakeTeamGateway()
      ..projects = [summary('a', name: 'A'), summary('b', name: 'B')];
    team.details[focus] = working(focus, name: focus.toUpperCase());
    await open();
    expect(team.getCalls, contains(other));
    expect(read().failure, isNull);
    expect(read().focusId, focus);
    expect(read().details.keys, [focus]);
    final plan = dailyPlan(read().liveProjects!, read().details, detailBase);
    expect(
      [for (final item in plan.items) (item.project.id, item.kind)],
      [(focus, DailyPlanKind.running), (other, DailyPlanKind.idle)],
    );
  });

  test('liste 401: hata kalır, akış açılmaz', () async {
    team.listFailure = const Unauthorized();
    await open();
    expect(read().failure, isA<Unauthorized>());
    expect(team.streamCalls, isEmpty);
  });

  test('ulaşılamazsa hata; yeniden denemede düzelir', () async {
    team.listFailure = const Unreachable();
    await open();
    expect(read().failure, isA<Unreachable>());
    team.listFailure = null;
    await notifier().refresh();
    await settle();
    expect(read().failure, isNull);
    expect(read().focusId, 'a');
  });

  test('akıştan 401 gelirse akış kapanır ve hata gösterilir', () async {
    await open();
    team.emitError(const Unauthorized());
    await settle();
    expect(read().failure, isA<Unauthorized>());
    expect(team.openStreams, 0);
  });

  testWidgets('görünürken 15 saniyede bir yeniden okur, gizliyken durur', (
    t,
  ) async {
    container = ProviderContainer(
      overrides: [teamGatewayProvider.overrideWithValue(team)],
    );
    sub = container.listen(todayProvider, (_, _) {});
    notifier().setVisible(true);
    await t.pump();
    expect(team.listCalls, 1);
    await t.pump(const Duration(seconds: 14));
    expect(team.listCalls, 1);
    await t.pump(const Duration(seconds: 1));
    expect(team.listCalls, 2);
    await t.pump(const Duration(seconds: 15));
    expect(team.listCalls, 3);

    notifier().setVisible(false);
    await t.pump(const Duration(seconds: 60));
    expect(team.listCalls, 3);
    expect(team.openStreams, 0);
    container.dispose();
    container = ProviderContainer(
      overrides: [teamGatewayProvider.overrideWithValue(team)],
    );
    sub = container.listen(todayProvider, (_, _) {});
  });

  group('arka plan yoklaması', () {
    Future<void> openFake(WidgetTester t) async {
      container = ProviderContainer(
        overrides: [teamGatewayProvider.overrideWithValue(team)],
      );
      sub = container.listen(todayProvider, (_, _) {});
      notifier().setVisible(true);
      await t.pump();
      await t.pump();
    }

    testWidgets('tek başarısız yoklama ofisi ve akışı bozmaz', (t) async {
      await openFake(t);
      expect(read().focusId, 'a');
      expect(team.openStreams, 1);
      team.listFailure = const Unreachable();
      await t.pump(todayRefreshInterval);
      await t.pump();
      expect(team.listCalls, 2);
      expect(read().failure, isNull);
      expect(read().focusId, 'a');
      expect(read().focus?.id, 'a');
      expect(team.openStreams, 1);
      // Düzelince yoklama sürer.
      team.listFailure = null;
      await t.pump(todayRefreshInterval);
      await t.pump();
      expect(read().failure, isNull);
      expect(team.openStreams, 1);
      notifier().setVisible(false);
    });

    testWidgets('açık yenileme hatayı gösterir ve akışı kapatır', (t) async {
      await openFake(t);
      team.listFailure = const Unreachable();
      unawaited(notifier().refresh());
      await t.pump();
      await t.pump();
      expect(read().failure, isA<Unreachable>());
      expect(read().projects, isNotNull);
      expect(team.openStreams, 0);
      notifier().setVisible(false);
    });

    testWidgets('yoklamada 401 kalıcıdır', (t) async {
      await openFake(t);
      team.listFailure = const Unauthorized();
      await t.pump(todayRefreshInterval);
      await t.pump();
      expect(read().failure, isA<Unauthorized>());
      expect(team.openStreams, 0);
      notifier().setVisible(false);
    });
  });

  group('hedefler', () {
    Goal goal(String id, GoalHorizon h) => Goal(
      id: id,
      title: id,
      horizon: h,
      createdAt: DateTime.utc(2026, 11, 30, 8),
    );

    test('projelerle birlikte okunur', () async {
      team.goals = [goal('g1', GoalHorizon.day)];
      await open();
      expect(read().projects?.map((p) => p.id), ['a']);
      expect(read().goals.goals?.map((g) => g.id), ['g1']);
      expect(read().goals.unsupported, isFalse);
      expect(read().goals.visible, isTrue);
      expect(team.goalListCalls, 1);
    });

    test('boş liste: bölüm görünür', () async {
      team.goals = [];
      await open();
      expect(read().goals.goals, isEmpty);
      expect(read().goals.visible, isTrue);
    });

    test('desteklenmiyor (404): bölüm gizli, projeler görünür', () async {
      team.goals = null;
      await open();
      expect(read().goals.unsupported, isTrue);
      expect(read().goals.visible, isFalse);
      expect(read().failure, isNull);
      expect(read().projects?.map((p) => p.id), ['a']);
      expect(read().focusId, 'a');
    });

    test('hedef okuması düşerse projeler yine görünür', () async {
      team.goalListFailure = const Unreachable();
      await open();
      expect(read().failure, isNull);
      expect(read().projects?.map((p) => p.id), ['a']);
      expect(read().goals.failure, isA<Unreachable>());
      expect(read().goals.goals, isNull);
      expect(read().goals.visible, isTrue);
    });

    test('hata sonrası yenilemede düzelir', () async {
      team.goalListFailure = const Unexpected('500');
      await open();
      expect(read().goals.failure, isA<Unexpected>());
      team.goalListFailure = null;
      team.goals = [goal('g1', GoalHorizon.week)];
      await notifier().refresh();
      expect(read().goals.failure, isNull);
      expect(read().goals.goals?.single.id, 'g1');
    });

    test('ekleme başarılı: null döner, liste yeniden okunur', () async {
      team.goals = [];
      await open();
      final calls = team.goalListCalls;
      final failure = await notifier().addGoal('Yeni', GoalHorizon.month);
      expect(failure, isNull);
      expect(team.addGoalCalls, [('Yeni', GoalHorizon.month)]);
      expect(team.goalListCalls, greaterThan(calls));
      expect(read().goals.goals?.single.title, 'Yeni');
    });

    test('ekleme 409: köprünün iletisi döner, yinelenmez', () async {
      team.goals = [];
      await open();
      team.goalFailures.add(const Rejected('Bu ufuk dolu.'));
      final failure = await notifier().addGoal('Yeni', GoalHorizon.day);
      expect(
        failure,
        isA<Rejected>().having((r) => r.message, 'message', 'Bu ufuk dolu.'),
      );
      expect(team.addGoalCalls, hasLength(1));
      expect(read().goals.goals, isEmpty);
    });

    test('arşiv: liste yeniden okunur, hedef düşer', () async {
      team.goals = [goal('g1', GoalHorizon.day), goal('g2', GoalHorizon.day)];
      await open();
      final failure = await notifier().archiveGoal('g1');
      expect(failure, isNull);
      expect(team.archiveGoalCalls, ['g1']);
      expect(read().goals.goals?.map((g) => g.id), ['g2']);
    });

    test('arşiv hatası döner, liste kalır', () async {
      team.goals = [goal('g1', GoalHorizon.day)];
      await open();
      team.goalFailures.add(const Unreachable());
      final failure = await notifier().archiveGoal('g1');
      expect(failure, isA<Unreachable>());
      expect(read().goals.goals?.single.id, 'g1');
    });

    test('arka plan okumasında geçici hata yüklü listeyi korur', () async {
      team.goals = [goal('g1', GoalHorizon.day)];
      await open();
      team.goalListFailure = const Unreachable();
      await notifier().refresh(background: true);
      expect(read().goals.failure, isNull);
      expect(read().goals.goals?.single.id, 'g1');
    });

    test('proje listesi düşerse hedefler kalır', () async {
      team.goals = [goal('g1', GoalHorizon.day)];
      await open();
      team.listFailure = const Unreachable();
      await notifier().refresh();
      expect(read().failure, isA<Unreachable>());
      expect(read().goals.goals?.single.id, 'g1');
    });
  });
  group('özet', () {
    Digest digest({int done = 3, List<String>? lines}) => decodeDigest(
      digestJson(done: done, lines: lines ?? ['$done iş bitti.']),
    );

    test('projeler ve hedeflerle birlikte okunur', () async {
      team.goals = [];
      team.digest = digest();
      await open();
      expect(read().projects?.map((p) => p.id), ['a']);
      expect(read().goals.visible, isTrue);
      expect(read().digest.digest?.done, 3);
      expect(read().digest.unsupported, isFalse);
      expect(read().digest.visible, isTrue);
      expect(team.digestCalls, 1);
    });

    test('desteklenmiyor (404): kart gizli, ötekiler görünür', () async {
      team.goals = [];
      team.digest = null;
      await open();
      expect(read().digest.unsupported, isTrue);
      expect(read().digest.visible, isFalse);
      expect(read().failure, isNull);
      expect(read().projects?.map((p) => p.id), ['a']);
      expect(read().goals.visible, isTrue);
    });

    test('özet okuması düşerse projeler ve hedefler yine görünür', () async {
      team.goals = [];
      team.digestFailure = const Unreachable();
      await open();
      expect(read().failure, isNull);
      expect(read().projects?.map((p) => p.id), ['a']);
      expect(read().goals.visible, isTrue);
      expect(read().digest.failure, isA<Unreachable>());
      expect(read().digest.visible, isFalse);
    });

    test('arka plan okumasında geçici hata yüklü özeti korur', () async {
      team.digest = digest();
      await open();
      team.digestFailure = const Unexpected('500');
      await notifier().refresh(background: true);
      expect(read().digest.failure, isNull);
      expect(read().digest.digest?.done, 3);
      expect(read().digest.visible, isTrue);
    });

    test('açık yenilemede hata özeti düşürür, sonra düzelir', () async {
      team.digest = digest();
      await open();
      team.digestFailure = const Unreachable();
      await notifier().refresh();
      expect(read().digest.failure, isA<Unreachable>());
      expect(read().digest.visible, isFalse);
      expect(read().projects?.map((p) => p.id), ['a']);
      team.digestFailure = null;
      team.digest = digest(done: 5);
      await notifier().refresh();
      expect(read().digest.failure, isNull);
      expect(read().digest.digest?.done, 5);
    });

    test('yenileme yeni özeti getirir', () async {
      team.digest = digest();
      await open();
      team.digest = digest(done: 4, lines: ['4 iş bitti.', 'Yeni satır.']);
      await notifier().refresh(background: true);
      expect(read().digest.digest?.lines, ['4 iş bitti.', 'Yeni satır.']);
    });

    test('proje listesi düşerse özet kalır', () async {
      team.digest = digest();
      await open();
      team.listFailure = const Unreachable();
      await notifier().refresh();
      expect(read().failure, isA<Unreachable>());
      expect(read().digest.digest?.done, 3);
    });

    test('akış olayı özeti korur', () async {
      team.digest = digest();
      await open();
      team.emit(event(9, jobId: 'a-d', agent: 'gelistirici'));
      await settle();
      expect(read().events.map((e) => e.globalId), contains(9));
      expect(read().digest.digest?.done, 3);
    });
  });
}

/// Her akışın dinleyicisini proje kimliğiyle saklar; test, abonelik
/// kapandıktan sonra eski dinleyiciyi doğrudan çağırabilir (F4).
class _TappedGateway extends FakeTeamGateway {
  final Map<String, void Function(TeamEvent)> handlers = {};

  @override
  Stream<TeamEvent> projectEvents(
    String projectId, {
    int afterGlobalId = 0,
    void Function()? onConnected,
  }) => _TapStream(
    super.projectEvents(
      projectId,
      afterGlobalId: afterGlobalId,
      onConnected: onConnected,
    ),
    (onData) => handlers[projectId] = onData,
  );
}

class _TapStream extends Stream<TeamEvent> {
  _TapStream(this._inner, this._tap);

  final Stream<TeamEvent> _inner;
  final void Function(void Function(TeamEvent)) _tap;

  @override
  StreamSubscription<TeamEvent> listen(
    void Function(TeamEvent event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    if (onData != null) _tap(onData);
    return _inner.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}
