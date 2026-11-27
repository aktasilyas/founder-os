import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/merge_gate.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';

import '../../support/team_fixture.dart';

TeamEvent ev(
  int id,
  String text, {
  String agent = 'gelistirici',
  String jobId = 'j1',
  String type = 'tool',
}) => decodeEvent(
  eventJson(
    globalId: id,
    seq: id,
    type: type,
    text: text,
    agent: agent,
    jobId: jobId,
  ),
);

void main() {
  group('isMergeGate', () {
    test('kapı adı birlestirme ise birleştirmedir', () {
      expect(isMergeGate('birlestirme', TeamStage.develop), isTrue);
    });
    test('kapı kapsam ise aşama review olsa da kapsamdır', () {
      expect(isMergeGate('kapsam', TeamStage.review), isFalse);
    });
    test('kapı adı bilinmiyorsa aşama review birleştirmedir', () {
      expect(isMergeGate(null, TeamStage.review), isTrue);
      expect(isMergeGate('x', TeamStage.review), isTrue);
      expect(isMergeGate(null, TeamStage.scope), isFalse);
    });
    test('plan kapısı birleştirme sayılmaz', () {
      expect(isMergeGate('plan', TeamStage.plan), isFalse);
    });
  });

  group('isPlanGate', () {
    test('kapı adı plan ise plandır', () {
      expect(isPlanGate('plan', TeamStage.plan), isTrue);
      expect(isPlanGate('plan', TeamStage.develop), isTrue);
    });
    test('kapsam ve birleştirme kapısı plan değildir', () {
      expect(isPlanGate('kapsam', TeamStage.plan), isFalse);
      expect(isPlanGate('birlestirme', TeamStage.plan), isFalse);
    });
    test('kapı adı bilinmiyorsa aşama plan plandır', () {
      expect(isPlanGate(null, TeamStage.plan), isTrue);
      expect(isPlanGate('x', TeamStage.plan), isTrue);
      expect(isPlanGate(null, TeamStage.scope), isFalse);
      expect(isPlanGate('x', TeamStage.review), isFalse);
    });
  });

  group('latestToolEvent', () {
    test('işin en yeni araç olayı; başka iş, mesaj ve köprü dışlanır', () {
      final events = [
        ev(1, 'a'),
        ev(5, 'b'),
        ev(3, 'c'),
        ev(9, 'başka', jobId: 'j2'),
        ev(8, 'ileti', type: 'message'),
        ev(7, 'köprü', agent: 'kopru'),
      ];
      expect(latestToolEvent('j1', events)?.globalId, 5);
    });
    test('includeBridge köprü olaylarını da sayar', () {
      final events = [ev(5, 'b'), ev(7, 'köprü', agent: 'kopru')];
      expect(latestToolEvent('j1', events, includeBridge: true)?.globalId, 7);
    });
    test('olay yoksa null', () {
      expect(latestToolEvent('j1', const []), isNull);
    });
  });
}
