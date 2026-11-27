import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/feed_highlights.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_project.dart';

import '../../support/team_fixture.dart';

TeamProject project(List<Map<String, Object?>> jobs) => decodeProject(
  projectDetailJson(
    summary: projectSummaryJson(phase: 'working', stage: 'develop', gate: null),
    jobs: jobs,
  ),
);

TeamEvent ev(
  int id,
  String type,
  String text, {
  String agent = 'gelistirici',
  String jobId = 'j-dev',
  String stage = 'develop',
}) => decodeEvent(
  eventJson(
    globalId: id,
    seq: id,
    type: type,
    text: text,
    agent: agent,
    jobId: jobId,
    stage: stage,
  ),
);

void main() {
  final running = project([
    jobJson(id: 'j-research', stage: 'research', status: 'done'),
    jobJson(id: 'j-dev', stage: 'develop', status: 'running'),
  ]);

  test('30 olaydan en çok 6, yeni → eski, koşan işin son tool olayı ilk', () {
    final events = <TeamEvent>[
      for (var i = 1; i <= 24; i++)
        ev(i, i.isEven ? 'tool' : 'message', 'olay $i'),
      ev(
        25,
        'result',
        'Araştırma belgesi',
        agent: 'arastirmaci',
        jobId: 'j-research',
        stage: 'research',
      ),
      ev(26, 'error', 'Bir hata', agent: 'kopru'),
      ev(27, 'status', 'Onaylandı.', agent: 'kullanici', stage: 'scope'),
      ev(28, 'tool', 'flutter test: geçti', agent: 'kopru', stage: 'verify'),
      ev(29, 'message', 'düşünüyorum'),
      ev(30, 'tool', 'Write: lib/a.dart'),
    ];
    final picked = feedHighlights(running, events);
    expect(picked.map((e) => e.globalId), [30, 28, 27, 26, 25]);
    expect(picked.length, lessThanOrEqualTo(6));
    expect(picked.first.text, 'Write: lib/a.dart');
  });

  test('max sınırı uygulanır', () {
    final events = [
      for (var i = 1; i <= 10; i++)
        ev(i, 'result', 'belge $i', agent: 'arastirmaci'),
    ];
    expect(feedHighlights(running, events), hasLength(6));
    expect(feedHighlights(running, events, max: 3).map((e) => e.globalId), [
      10,
      9,
      8,
    ]);
    expect(feedHighlights(running, events).first.globalId, 10);
  });

  test('message ve ara tool olayları yok', () {
    final events = [
      ev(1, 'tool', 'Read: a'),
      ev(2, 'tool', 'Read: b'),
      ev(3, 'message', 'merhaba'),
      ev(4, 'tool', 'Read: c'),
    ];
    final picked = feedHighlights(running, events);
    expect(picked.map((e) => e.globalId), [4]);
  });

  test('iş koşmuyorsa son tool olayı öne çıkmaz', () {
    final idle = project([
      jobJson(id: 'j-dev', stage: 'develop', status: 'done'),
    ]);
    final events = [ev(1, 'tool', 'Read: a'), ev(2, 'tool', 'Read: b')];
    expect(feedHighlights(idle, events), isEmpty);
  });

  test('başka işin tool olayı koşan iş sayılmaz', () {
    final events = [
      ev(1, 'tool', 'Read: a', jobId: 'j-research'),
      ev(2, 'tool', 'Read: b', jobId: 'j-dev'),
    ];
    final picked = feedHighlights(running, events);
    expect(picked.map((e) => e.globalId), [2]);
  });

  test('kopru olmayan ajanın tool olayı doğrulama satırı sayılmaz', () {
    final idle = project([
      jobJson(id: 'j-dev', stage: 'develop', status: 'done'),
    ]);
    final events = [
      ev(1, 'tool', 'flutter test: geçti', agent: 'gelistirici'),
      ev(2, 'tool', 'flutter test: geçti', agent: 'kopru', stage: 'verify'),
    ];
    expect(feedHighlights(idle, events).map((e) => e.globalId), [2]);
  });

  test('aynı olay iki kez gelirse tek sayılır; sıra karışık olsa da', () {
    final events = [
      ev(5, 'result', 'b'),
      ev(3, 'result', 'a'),
      ev(5, 'result', 'b'),
    ];
    expect(feedHighlights(running, events).map((e) => e.globalId), [5, 3]);
  });

  test('olay yok', () {
    expect(feedHighlights(running, const []), isEmpty);
  });

  test(
    'kendiliğinden birleştirme öne çıkar; köprünün diğer durumları çıkmaz',
    () {
      final idle = project([
        jobJson(id: 'j-merge', stage: 'merge', status: 'done'),
      ]);
      final events = [
        ev(1, 'status', 'Sıraya alındı', agent: 'kopru', stage: 'merge'),
        ev(2, 'status', 'Birleştirme başladı.', agent: 'kopru', stage: 'merge'),
        ev(
          3,
          'status',
          'Fatura ekleme ana dala birleştirildi.',
          agent: 'kopru',
          stage: 'merge',
        ),
        ev(4, 'status', 'Doğrulama başladı.', agent: 'kopru', stage: 'verify'),
        ev(
          5,
          'status',
          'Ana dala birleştirildi.',
          agent: 'kopru',
          stage: 'merge',
        ),
      ];
      expect(feedHighlights(idle, events).map((e) => e.globalId), [3]);
    },
  );
}
