import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

import '../../support/fake_team.dart';
import '../../support/team_details.dart';

/// F1-UU2: geliştirmesi düşen proje; varsayılan hâliyle not alır.
TeamProject _developFailed({
  TeamJobStatus status = TeamJobStatus.failed,
  TeamStage stage = TeamStage.develop,
  int? featureSeq = 2,
  String? branch = 'ozellik/02-aaaaaaaa',
}) => project(
  phase: TeamPhase.failed,
  stage: stage,
  jobs: [
    TeamJob(
      id: 'j-develop',
      projectId: 'not-defteri',
      stage: stage,
      status: status,
      createdAt: detailBase,
      updatedAt: detailBase,
      error: 'Geliştirici değişiklik yapmadı.',
      featureSeq: featureSeq,
      branch: branch,
    ),
  ],
);

/// F1-UU2: not almayan işler.
List<TeamProject> _developNotNotable() => [
  _developFailed(status: TeamJobStatus.cancelled),
  _developFailed(featureSeq: null),
  _developFailed(branch: null),
  _developFailed(branch: ' '),
  _developFailed(stage: TeamStage.spec),
  _developFailed(stage: TeamStage.review),
];

void main() {
  late FakeTeamGateway team;
  late ProviderContainer container;
  late ProviderSubscription<ProjectDetailState> sub;
  var disposed = false;

  ProjectDetailState read() =>
      container.read(projectDetailProvider('not-defteri'));
  ProjectDetailNotifier notifier() =>
      container.read(projectDetailProvider('not-defteri').notifier);

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> open() async {
    container = ProviderContainer(
      overrides: [teamGatewayProvider.overrideWithValue(team)],
    );
    sub = container.listen(projectDetailProvider('not-defteri'), (_, _) {});
    await settle();
  }

  setUp(() {
    disposed = false;
    team = FakeTeamGateway();
    team.details['not-defteri'] = scopeGateProject();
  });

  tearDown(() {
    if (disposed) return;
    sub.close();
    container.dispose();
  });

  test('projeyi yükler ve akışa baştan abone olur', () async {
    await open();
    expect(read().project?.gate, 'kapsam');
    expect(team.streamCalls, [('not-defteri', 0)]);
    expect(read().connection, FeedConnection.live);
  });

  test('olaylar globalId sırasıyla ve yinelemesiz', () async {
    team.history.addAll([event(2), event(1)]);
    await open();
    team
      ..emit(event(2))
      ..emit(event(3));
    await settle();
    expect(read().events.map((e) => e.globalId), [1, 2, 3]);
  });

  test('gate, result ve error olayında proje yeniden okunur', () async {
    await open();
    for (final type in [
      TeamEventType.gate,
      TeamEventType.result,
      TeamEventType.error,
    ]) {
      final before = team.getCalls.length;
      team.emit(event(10 + type.index, type: type));
      await settle();
      expect(team.getCalls.length, greaterThan(before), reason: type.name);
    }
  });

  test('aşama değişen ilk olayda yeniden okur, sonrakilerde okumaz', () async {
    team.history.add(event(1));
    await open();
    final before = team.getCalls.length;
    team.emit(event(2, stage: TeamStage.scope, agent: 'sef'));
    await settle();
    expect(team.getCalls.length, before + 1);
    team.emit(event(3, stage: TeamStage.scope, agent: 'sef'));
    await settle();
    expect(team.getCalls.length, before + 1);
  });

  test(
    'aynı aşamada köprünün durum olayı (otomatik birleştirme) okutur',
    () async {
      team.history.add(
        event(
          1,
          stage: TeamStage.merge,
          agent: 'kopru',
          type: TeamEventType.status,
        ),
      );
      await open();
      final before = team.getCalls.length;
      team.emit(
        event(
          2,
          stage: TeamStage.merge,
          agent: 'kopru',
          type: TeamEventType.status,
          text: 'Not listeleme ana dala birleştirildi.',
        ),
      );
      await settle();
      expect(team.getCalls.length, greaterThan(before));
    },
  );

  test(
    'E1: aynı aşamada köprünün durum olayı (develop) bir kez okutur',
    () async {
      team.history.add(
        event(1, stage: TeamStage.develop, agent: 'gelistirici'),
      );
      await open();
      final before = team.getCalls.length;
      team.emit(
        event(
          2,
          stage: TeamStage.develop,
          agent: 'kopru',
          type: TeamEventType.status,
          text: 'Koşu iptal edildi.',
        ),
      );
      await settle();
      expect(team.getCalls.length, before + 1);
    },
  );

  test('E2: aynı aşamada başka ajanın durum olayı okutmaz', () async {
    team.history.add(event(1, stage: TeamStage.develop, agent: 'gelistirici'));
    await open();
    final before = team.getCalls.length;
    team
      ..emit(
        event(
          2,
          stage: TeamStage.develop,
          agent: 'sef',
          type: TeamEventType.status,
        ),
      )
      ..emit(
        event(
          3,
          stage: TeamStage.develop,
          agent: 'bilinmeyen',
          type: TeamEventType.status,
        ),
      );
    await settle();
    expect(team.getCalls.length, before);
  });

  test(
    'E3: aynı globalId ile köprü durum olayı iki kez bir kez okutur',
    () async {
      team.history.add(
        event(1, stage: TeamStage.develop, agent: 'gelistirici'),
      );
      await open();
      final before = team.getCalls.length;
      final cancelled = event(
        2,
        stage: TeamStage.develop,
        agent: 'kopru',
        type: TeamEventType.status,
        text: 'Koşu iptal edildi.',
      );
      team
        ..emit(cancelled)
        ..emit(cancelled);
      await settle();
      expect(team.getCalls.length, before + 1);
    },
  );

  test('Unreachable hatası şeridi açar, sonraki olay kapatır', () async {
    await open();
    team.emitError(const Unreachable());
    await settle();
    expect(read().connection, FeedConnection.reconnecting);
    team.emit(event(5));
    await settle();
    expect(read().connection, FeedConnection.live);
    expect(read().events.single.globalId, 5);
  });

  test('feedReady: bağlantı ya da olay gelene dek false (A38)', () async {
    await open();
    expect(read().feedReady, isFalse);
    team.connect();
    await settle();
    expect(read().feedReady, isTrue);
  });

  test('feedReady: geçmiş olay gelince true', () async {
    team.history.add(event(1));
    await open();
    expect(read().feedReady, isTrue);
  });

  test('feedReady: akış hatasında true (şerit konuşur)', () async {
    await open();
    team.emitError(const Unreachable());
    await settle();
    expect(read().feedReady, isTrue);
  });

  test('yeniden bağlanınca olay gelmese de şerit kalkar', () async {
    await open();
    team.emitError(const Unreachable());
    await settle();
    expect(read().connection, FeedConnection.reconnecting);
    team.connect();
    await settle();
    expect(read().connection, FeedConnection.live);
    expect(read().events, isEmpty);
  });

  test('archive: süren iş varsa gönderilmez', () async {
    team.details['not-defteri'] = workingProject();
    await open();
    expect(await notifier().archive(), isA<ActionIgnored>());
    expect(team.archiveCalls, isEmpty);
  });

  test(
    'eylemde TeamException dışı hata ActionFailed(Unexpected) olur',
    () async {
      await open();
      team.actionError = StateError('beklenmedik');
      final outcome = await notifier().approve();
      expect(outcome, isA<ActionFailed>());
      expect((outcome as ActionFailed).failure, isA<Unexpected>());
      expect(read().busyAction, isNull);
    },
  );

  test('akıştan 401: yetkisiz, abonelik kapanır, yeniden okuma yok', () async {
    await open();
    team.emitError(const Unauthorized());
    await settle();
    expect(read().failure, isA<Unauthorized>());
    expect(team.streamOpen, isFalse);
    final before = team.getCalls.length;
    team.emit(event(9, type: TeamEventType.gate));
    await settle();
    expect(team.getCalls.length, before);
  });

  test('yüklemede 401: yetkisiz', () async {
    team.getFailure = const Unauthorized();
    await open();
    expect(read().failure, isA<Unauthorized>());
    expect(read().project, isNull);
  });

  test(
    'approve: çift çağrıda tek istek; busyAction eşzamanlı kurulur',
    () async {
      await open();
      final gate = team.actionGate = Completer<void>();
      final first = notifier().approve();
      expect(read().busyAction, DetailAction.approve);
      final second = notifier().approve();
      gate.complete();
      expect(await first, isA<ActionDone>());
      expect(await second, isA<ActionIgnored>());
      expect(team.decideCalls, [('j-scope', true, null)]);
      // Meşguliyet yeniden okuma bitince kalkar (S2).
      await settle();
      expect(read().busyAction, isNull);
    },
  );

  test('approve 409: hata yok, proje yeniden okunur', () async {
    await open();
    team.actionFailures.add(const Rejected('İş kapıda değil.'));
    final before = team.getCalls.length;
    final outcome = await notifier().approve();
    await settle();
    expect(outcome, isA<ActionIgnored>());
    expect(team.getCalls.length, greaterThan(before));
  });

  test('reject gerekçeyi note olarak gönderir', () async {
    await open();
    await notifier().reject('Kapsam çok geniş');
    expect(team.decideCalls, [('j-scope', false, 'Kapsam çok geniş')]);
  });

  test('retry son işi, cancel koşan işi hedefler', () async {
    team.details['not-defteri'] = failedProject();
    await open();
    await notifier().retry();
    expect(team.retryCalls, ['j-verify']);

    team.details['not-defteri'] = workingProject();
    await notifier().reload();
    await notifier().cancel();
    expect(team.cancelCalls, ['j-develop']);
  });

  test('retry Unreachable: hata döner', () async {
    team.details['not-defteri'] = failedProject();
    await open();
    team.actionFailures.add(const Unreachable());
    final outcome = await notifier().retry();
    expect(outcome, isA<ActionFailed>());
    expect((outcome as ActionFailed).failure, isA<Unreachable>());
  });

  group('MA-2 geliştiriciye geri gönder', () {
    test('userFixable: yalnız düşmüş, verify, maddeli ve fixable iş', () {
      TeamJob last(TeamProject p) => p.jobs.last;
      expect(userFixable(last(fixableProject())), isTrue);
      expect(
        userFixable(last(fixableProject(status: TeamJobStatus.cancelled))),
        isFalse,
      );
      expect(userFixable(last(fixableProject(featureSeq: null))), isFalse);
      expect(userFixable(last(fixableProject(fixable: false))), isFalse);
      expect(userFixable(last(fixableProject(fixable: null))), isFalse);
      expect(
        userFixable(last(fixableProject(stage: TeamStage.develop))),
        isFalse,
      );
      expect(userFixable(last(failedProject())), isFalse);
    });

    test('uygun işte not gider; dönen iş ActionDone.value', () async {
      team.details['not-defteri'] = fixableProject();
      team.retryResult = userFixJob();
      await open();
      final outcome = await notifier().retry(note: 'testi düzelt');
      expect(team.retryCalls, ['j-verify']);
      expect(team.retryNotes, ['testi düzelt']);
      expect((outcome as ActionDone).value, same(team.retryResult));
    });

    test('uygun işte notsuz istek gövdesiz gider', () async {
      team.details['not-defteri'] = fixableProject();
      await open();
      await notifier().retry();
      expect(team.retryNotes, [null]);
    });

    test('uygun olmayan işte not gönderilmez', () async {
      for (final p in [
        failedProject(),
        fixableProject(status: TeamJobStatus.cancelled),
        fixableProject(featureSeq: null),
        fixableProject(fixable: false),
      ]) {
        team = FakeTeamGateway()..details['not-defteri'] = p;
        await open();
        await notifier().retry(note: 'not');
        expect(team.retryNotes, [null]);
        sub.close();
        container.dispose();
      }
      disposed = true;
    });

    test('developNotable: yalnız düşmüş, maddeli, dallı geliştirme', () {
      final job = _developFailed().jobs.last;
      expect(developNotable(job), isTrue);
      expect(takesRetryNote(job), isTrue);
      expect(userFixable(job), isFalse);
      for (final p in _developNotNotable()) {
        expect(takesRetryNote(p.jobs.last), isFalse);
      }
      final verify = fixableProject().jobs.last;
      expect(developNotable(verify), isFalse);
      expect(takesRetryNote(verify), isTrue);
    });

    test('düşen geliştirmede not gider; notsuz istek gövdesiz', () async {
      team.details['not-defteri'] = _developFailed();
      await open();
      await notifier().retry(note: 'düğmeyi ekle');
      await settle();
      await notifier().retry();
      expect(team.retryCalls, ['j-develop', 'j-develop']);
      expect(team.retryNotes, ['düğmeyi ekle', null]);
    });

    test('not almayan geliştirme işinde not gönderilmez', () async {
      for (final p in _developNotNotable()) {
        team = FakeTeamGateway()..details['not-defteri'] = p;
        await open();
        await notifier().retry(note: 'not');
        expect(team.retryNotes, [null]);
        sub.close();
        container.dispose();
      }
      disposed = true;
    });

    test('düşen geliştirmede eşzamanlı retry: tek istek', () async {
      team.details['not-defteri'] = _developFailed();
      await open();
      final gate = team.actionGate = Completer<void>();
      final first = notifier().retry(note: 'a');
      final second = notifier().retry(note: 'b');
      gate.complete();
      expect(await first, isA<ActionDone>());
      expect(await second, isA<ActionIgnored>());
      expect(team.retryNotes, ['a']);
    });

    test('eşzamanlı retry: tek istek', () async {
      team.details['not-defteri'] = fixableProject();
      await open();
      final gate = team.actionGate = Completer<void>();
      final first = notifier().retry(note: 'a');
      final second = notifier().retry(note: 'b');
      gate.complete();
      expect(await first, isA<ActionDone>());
      expect(await second, isA<ActionIgnored>());
      expect(team.retryNotes, ['a']);
    });

    test('409: metin durumda kalır, yeniden okumada silinmez', () async {
      team.details['not-defteri'] = fixableProject();
      await open();
      team.actionFailures.add(const Rejected('Proje klasörü bulunamadı.'));
      final outcome = await notifier().retry();
      await settle();
      expect(outcome, isA<ActionFailed>());
      expect(read().retryRejection, (
        jobId: 'j-verify',
        message: 'Proje klasörü bulunamadı.',
      ));
      await notifier().reload();
      expect(read().retryRejection?.message, 'Proje klasörü bulunamadı.');
    });

    test('409 metni son iş değişince silinir', () async {
      team.details['not-defteri'] = fixableProject();
      await open();
      team.actionFailures.add(const Rejected('Ret.'));
      await notifier().retry();
      await settle();
      expect(read().retryRejection, isNotNull);
      team.details['not-defteri'] = workingProject();
      await notifier().reload();
      expect(read().retryRejection, isNull);
    });

    test('409 sonrası başarılı retry metni siler', () async {
      team.details['not-defteri'] = fixableProject();
      await open();
      team.actionFailures.add(const Rejected('Ret.'));
      await notifier().retry();
      await settle();
      expect(await notifier().retry(), isA<ActionDone>());
      expect(read().retryRejection, isNull);
    });

    test('Unreachable kalıcı ret yazmaz', () async {
      team.details['not-defteri'] = fixableProject();
      await open();
      team.actionFailures.add(const Unreachable());
      expect(await notifier().retry(), isA<ActionFailed>());
      expect(read().retryRejection, isNull);
    });
  });

  test('archive projeyi kaldırır', () async {
    team.details['not-defteri'] = project(phase: TeamPhase.stopped);
    await open();
    expect(await notifier().archive(), isA<ActionDone>());
    expect(team.archiveCalls, ['not-defteri']);
  });

  group('S2 eylemleri', () {
    test('revise kapıdaki işe notla gider', () async {
      team.details['not-defteri'] = planGateProject();
      await open();
      expect(await notifier().revise('CSV çıkar'), isA<ActionDone>());
      expect(team.reviseCalls, [('j-plan', 'CSV çıkar')]);
    });

    test('revise: kapı yokken istek gitmez', () async {
      team.details['not-defteri'] = workingProject();
      await open();
      expect(await notifier().revise('x'), isA<ActionIgnored>());
      expect(team.reviseCalls, isEmpty);
    });

    test('revise 409: metin ekrana döner (bayat sayılmaz)', () async {
      team.details['not-defteri'] = mergeGateProject();
      await open();
      team.actionFailures.add(const Rejected('Bu kapıda düzeltme istenemez.'));
      final outcome = await notifier().revise('x');
      expect(outcome, isA<ActionFailed>());
      expect(
        ((outcome as ActionFailed).failure as Rejected).message,
        'Bu kapıda düzeltme istenemez.',
      );
    });

    test('addRequest üç biçim: refSeq, refSeqsiz, gerekçeli', () async {
      team.details['not-defteri'] = buildingProject();
      await open();
      await notifier().addRequest('Tutar virgüllü olsun', refSeq: 1);
      await settle();
      await notifier().addRequest('Karanlık tema');
      await settle();
      await notifier().addRequest('Acil', overrideReason: 'müşteri bekliyor');
      expect(team.addRequestCalls, [
        ('not-defteri', 'Tutar virgüllü olsun', 1, null),
        ('not-defteri', 'Karanlık tema', null, null),
        ('not-defteri', 'Acil', null, 'müşteri bekliyor'),
      ]);
    });

    test('başarıdan sonra yeniden okuma bitmeden ikinci eylem yok', () async {
      team.details['not-defteri'] = buildingProject();
      await open();
      final reading = team.getGate = Completer<void>();
      expect(await notifier().addRequest('Bir'), isA<ActionDone>());
      expect(read().busyAction, DetailAction.request);
      expect(await notifier().addRequest('İki'), isA<ActionIgnored>());
      expect(await notifier().dropFeature(3), isA<ActionIgnored>());
      expect(team.addRequestCalls, hasLength(1));
      expect(team.dropCalls, isEmpty);
      team.getGate = null;
      reading.complete();
      await settle();
      expect(read().busyAction, isNull);
    });

    test('revise da yeniden okuma bitene dek meşgul kalır (R1)', () async {
      team.details['not-defteri'] = planGateProject();
      await open();
      final reading = team.getGate = Completer<void>();
      expect(await notifier().revise('a'), isA<ActionDone>());
      expect(read().busyAction, DetailAction.revise);
      expect(await notifier().revise('b'), isA<ActionIgnored>());
      expect(await notifier().approve(), isA<ActionIgnored>());
      expect(team.reviseCalls, [('j-plan', 'a')]);
      expect(team.decideCalls, isEmpty);
      team.getGate = null;
      reading.complete();
      await settle();
      expect(read().busyAction, isNull);
    });

    test('dropFeature da yeniden okuma bitene dek meşgul kalır', () async {
      team.details['not-defteri'] = buildingProject();
      await open();
      final reading = team.getGate = Completer<void>();
      expect(await notifier().dropFeature(4), isA<ActionDone>());
      expect(read().busyAction, DetailAction.drop);
      team.getGate = null;
      reading.complete();
      await settle();
      expect(read().busyAction, isNull);
    });

    test('addRequest: 201 sonrası gövde çözülemese de başarı', () async {
      team.details['not-defteri'] = buildingProject();
      await open();
      team.addRequestUndecodable = true;
      final before = team.getCalls.length;
      expect(await notifier().addRequest('x'), isA<ActionDone>());
      await settle();
      expect(team.addRequestCalls, hasLength(1));
      expect(team.getCalls.length, greaterThan(before));
    });

    test('409 activeProjects kural ve adlarla taşınır', () async {
      team.details['not-defteri'] = buildingProject();
      await open();
      team.actionFailures.add(
        const Rejected(
          'En çok 2 aktif proje olabilir.',
          rule: 'activeProjects',
          activeNames: ['A', 'B'],
        ),
      );
      final outcome = await notifier().addRequest('x', refSeq: 1);
      final f = (outcome as ActionFailed).failure as Rejected;
      expect(f.rule, 'activeProjects');
      expect(f.activeNames, ['A', 'B']);
      expect(team.addRequestCalls, hasLength(1));
    });
  });

  test('ekran kapanınca akış kapanır', () async {
    await open();
    expect(team.streamOpen, isTrue);
    sub.close();
    container.dispose();
    await settle();
    expect(team.streamOpen, isFalse);
    disposed = true;
  });
}
