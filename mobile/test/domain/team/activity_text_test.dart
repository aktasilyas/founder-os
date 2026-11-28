import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_event.dart';

import '../../support/team_fixture.dart';

TeamEvent ev(
  String type,
  String text, {
  String agent = 'gelistirici',
  String stage = 'develop',
}) =>
    decodeEvent(eventJson(type: type, text: text, agent: agent, stage: stage));

void main() {
  group('tool: tablodaki her satır', () {
    final cases = <(String, ActivityKind, String?)>[
      (
        'WebSearch: serbest çalışan fatura',
        ActivityKind.webSearch,
        'serbest çalışan fatura',
      ),
      (
        'WebFetch: https://www.example.com/a/b?q=1',
        ActivityKind.webFetch,
        'www.example.com',
      ),
      ('WebFetch: http://localhost:8080/x', ActivityKind.webFetch, 'localhost'),
      ('Read: lib/main.dart', ActivityKind.fileRead, 'main.dart'),
      (
        r'Read: C:\proje\lib\notes\note_list.dart',
        ActivityKind.fileRead,
        'note_list.dart',
      ),
      (
        'Write: test/note_list_test.dart',
        ActivityKind.fileWrite,
        'note_list_test.dart',
      ),
      ('Edit: lib/a.dart', ActivityKind.fileEdit, 'a.dart'),
      ('MultiEdit: lib/a.dart', ActivityKind.fileEdit, 'a.dart'),
      ('Glob: lib/**/*.dart', ActivityKind.fileSearch, null),
      ('Grep: TODO', ActivityKind.fileSearch, null),
      ('Bash: flutter test', ActivityKind.testsRun, null),
      ('Bash: flutter test --coverage', ActivityKind.testsRun, null),
      ('Bash: flutter analyze', ActivityKind.analyzeRun, null),
      (
        'Bash: flutter create --project-name merhaba --empty .',
        ActivityKind.projectCreated,
        null,
      ),
      ('Bash: flutter pub get', ActivityKind.packagesFetched, null),
      ('Bash: flutter pub add riverpod', ActivityKind.packagesFetched, null),
      ('Bash: dart format lib test', ActivityKind.codeFormatted, null),
      ('Bash: git status', ActivityKind.commandRun, 'git status'),
      ('Bash: ${'a' * 60}', ActivityKind.commandRun, 'a' * 40),
      ('PowerShell: dir', ActivityKind.commandRun, 'dir'),
      ('Reddedildi: Write', ActivityKind.denied, 'Write'),
    ];
    for (final (text, kind, arg) in cases) {
      test(text.length > 50 ? '${text.substring(0, 50)}…' : text, () {
        final a = activityText(ev('tool', text));
        expect(a.kind, kind);
        expect(a.arg, arg);
      });
    }
  });

  group('tool: köprünün doğrulama satırları', () {
    final cases = <String, ActivityKind>{
      'flutter test: geçti': ActivityKind.testsPassed,
      'flutter test: başarısız (çıkış 1)': ActivityKind.testsFailed,
      'flutter analyze: geçti': ActivityKind.analyzePassed,
      'flutter analyze: başarısız (çıkış 2)': ActivityKind.analyzeFailed,
      'flutter pub get: geçti': ActivityKind.packagesVerified,
    };
    cases.forEach((text, kind) {
      test(text, () {
        final a = activityText(
          ev('tool', text, agent: 'kopru', stage: 'verify'),
        );
        expect(a.kind, kind);
        expect(a.arg, isNull);
      });
    });

    test('pub get başarısız tanınan bir kind değildir: ham metin', () {
      final a = activityText(
        ev('tool', 'flutter pub get: başarısız (çıkış 1)', agent: 'kopru'),
      );
      expect(a.kind, ActivityKind.raw);
      expect(a.arg, 'flutter pub get: başarısız (çıkış 1)');
    });
  });

  group('result, gate, status', () {
    for (final stage in ['research', 'scope', 'develop', 'review']) {
      test('result $stage → stageFinished', () {
        final a = activityText(
          ev('result', '## Özet\nuzun belge', stage: stage),
        );
        expect(a.kind, ActivityKind.stageFinished);
        expect(a.arg, stage);
      });
    }

    test('result bilinmeyen aşamada ham metin', () {
      final a = activityText(ev('result', 'Koşu bitti.', stage: 'merge'));
      expect(a.kind, ActivityKind.raw);
    });

    test('gate kapsam ve birleştirme', () {
      final scope = activityText(
        ev('gate', 'kapsam', agent: 'kopru', stage: 'scope'),
      );
      expect(scope.kind, ActivityKind.awaitingGate);
      expect(scope.arg, 'kapsam');
      final merge = activityText(ev('gate', 'birlestirme', stage: 'review'));
      expect(merge.kind, ActivityKind.awaitingGate);
      expect(merge.arg, 'birlestirme');
    });

    final decisions = <(String, String, ActivityKind, String)>[
      ('Onaylandı.', 'scope', ActivityKind.userApproved, 'kapsam'),
      ('Onaylandı: iyi', 'scope', ActivityKind.userApproved, 'kapsam'),
      ('Reddedildi: eksik', 'scope', ActivityKind.userRejected, 'kapsam'),
      ('Onaylandı.', 'review', ActivityKind.userApproved, 'birlestirme'),
      (
        'Reddedildi: yetersiz',
        'review',
        ActivityKind.userRejected,
        'birlestirme',
      ),
    ];
    for (final (text, stage, kind, arg) in decisions) {
      test('kullanıcı kararı: $text @ $stage', () {
        final a = activityText(
          ev('status', text, agent: 'kullanici', stage: stage),
        );
        expect(a.kind, kind);
        expect(a.arg, arg);
      });
    }

    test('köprünün durum metni aynen (ham)', () {
      final a = activityText(
        ev('status', 'Doğrulama başladı.', agent: 'kopru', stage: 'verify'),
      );
      expect(a.kind, ActivityKind.raw);
      expect(a.arg, 'Doğrulama başladı.');
    });

    test('message ve error ilk satırı taşır', () {
      expect(
        activityText(ev('message', 'Önce testi yazıyorum.\nSonra kodu')).arg,
        'Önce testi yazıyorum.',
      );
      final err = activityText(ev('error', 'Zaman aşımı\nayrıntı\nayrıntı'));
      expect(err.kind, ActivityKind.raw);
      expect(err.arg, 'Zaman aşımı');
    });
  });

  group('K5: plan, görev tanımı ve kendiliğinden birleştirme', () {
    TeamEvent k5(
      String type,
      String text, {
      String agent = 'mimar',
      String stage = 'spec',
      int? featureSeq,
    }) => decodeEvent({
      ...eventJson(type: type, text: text, agent: agent, stage: stage),
      'featureSeq': featureSeq,
    });

    const titles = {1: 'Fatura ekleme', 2: 'Ödendi işaretleme'};

    test('spec sonucu: maddenin adıyla "görev tanımını yazdı"', () {
      final a = activityText(
        k5('result', '# Görev tanımı', featureSeq: 2),
        featureTitles: titles,
      );
      expect(a.kind, ActivityKind.specWritten);
      expect(a.arg, 'Ödendi işaretleme');
    });

    test('spec sonucu: ad bilinmiyorsa argümansız', () {
      expect(
        activityText(k5('result', '# G', featureSeq: 9), featureTitles: titles),
        const ActivityText(ActivityKind.specWritten),
      );
      expect(
        activityText(k5('result', '# G', featureSeq: 2)),
        const ActivityText(ActivityKind.specWritten),
      );
      expect(
        activityText(k5('result', '# G'), featureTitles: titles),
        const ActivityText(ActivityKind.specWritten),
      );
    });

    test('plan sonucu: aşama bitti (plan)', () {
      final a = activityText(k5('result', '# Mimari', stage: 'plan'));
      expect(a.kind, ActivityKind.stageFinished);
      expect(a.arg, 'plan');
    });

    test('köprünün birleştirme durumu: maddenin adı köprünün metninden', () {
      final a = activityText(
        k5(
          'status',
          'Fatura ekleme ana dala birleştirildi.',
          agent: 'kopru',
          stage: 'merge',
          featureSeq: 1,
        ),
      );
      expect(a.kind, ActivityKind.featureMerged);
      expect(a.arg, 'Fatura ekleme');
    });

    test('K4 birleştirme metni ve başka köprü durumları ham kalır', () {
      for (final text in [
        'Ana dala birleştirildi.',
        'Birleştirme başladı.',
        ' ana dala birleştirildi.',
      ]) {
        final a = activityText(
          k5('status', text, agent: 'kopru', stage: 'merge'),
        );
        expect(a.kind, ActivityKind.raw, reason: text);
      }
    });

    test('birleştirme metni başka aşamada ya da başka ajandan tanınmaz', () {
      expect(
        activityText(
          k5(
            'status',
            'X ana dala birleştirildi.',
            agent: 'kopru',
            stage: 'review',
          ),
        ).kind,
        ActivityKind.raw,
      );
      expect(
        activityText(
          k5(
            'status',
            'X ana dala birleştirildi.',
            agent: 'mimar',
            stage: 'merge',
          ),
        ).kind,
        ActivityKind.raw,
      );
    });

    test('plan kapısı', () {
      final a = activityText(k5('gate', 'plan', agent: 'kopru', stage: 'plan'));
      expect(a.kind, ActivityKind.awaitingGate);
      expect(a.arg, 'plan');
    });

    test('kullanıcının plan kararı', () {
      final ok = activityText(
        k5('status', 'Onaylandı.', agent: 'kullanici', stage: 'plan'),
      );
      expect(ok.kind, ActivityKind.userApproved);
      expect(ok.arg, 'plan');
      final no = activityText(
        k5('status', 'Reddedildi: eksik', agent: 'kullanici', stage: 'plan'),
      );
      expect(no.kind, ActivityKind.userRejected);
      expect(no.arg, 'plan');
    });

    test('"Düzeltme istendi": notun ilk satırıyla userRevised (S2)', () {
      final a = activityText(
        k5(
          'status',
          'Düzeltme istendi: daha az iş\nikinci satır',
          agent: 'kullanici',
          stage: 'plan',
        ),
      );
      expect(a.kind, ActivityKind.userRevised);
      expect(a.arg, 'daha az iş');
      final bare = activityText(
        k5('status', 'Düzeltme istendi.', agent: 'kullanici', stage: 'review'),
      );
      expect(bare.kind, ActivityKind.userRevised);
      expect(bare.arg, isNull);
      final long = activityText(
        k5(
          'status',
          'Düzeltme istendi: ${'uzun ' * 30}',
          agent: 'kullanici',
          stage: 'scope',
        ),
      );
      expect(long.arg!.runes.length, lessThanOrEqualTo(80));
    });

    test('"Düzeltme istendi" kullanıcıdan değilse tanınmaz', () {
      final a = activityText(
        k5('status', 'Düzeltme istendi: x', agent: 'kopru', stage: 'plan'),
      );
      expect(a.kind, ActivityKind.raw);
    });
  });

  test('şimdiki zaman bayrağı taşınır, tür aynı kalır', () {
    final past = activityText(ev('tool', 'Bash: flutter test'));
    final present = activityText(
      ev('tool', 'Bash: flutter test'),
      tense: ActivityTense.present,
    );
    expect(past.tense, ActivityTense.past);
    expect(present.tense, ActivityTense.present);
    expect(present.kind, past.kind);
    final write = activityText(
      ev('tool', 'Write: lib/a.dart'),
      tense: ActivityTense.present,
    );
    expect(write.arg, 'a.dart');
  });

  test('komut argümanında satır sonu ve fazla boşluk olmaz', () {
    final a = activityText(ev('tool', 'Bash: git\n  log   --oneline\r\n-5'));
    expect(a.kind, ActivityKind.commandRun);
    expect(a.arg, 'git log --oneline -5');
  });

  test('soluk: yalnız reddedilen komut', () {
    expect(activityText(ev('tool', 'Reddedildi: Bash')).muted, isTrue);
    expect(activityText(ev('tool', 'Read: a.dart')).muted, isFalse);
  });

  group('Review Focus 2: tanınmayan metin', () {
    test('bilinmeyen araç: metin aynen', () {
      final a = activityText(ev('tool', 'FooBar: bir şey'));
      expect(a.kind, ActivityKind.raw);
      expect(a.arg, 'FooBar: bir şey');
    });

    test('boş metin boş dönmez', () {
      for (final type in ['tool', 'message', 'status', 'error', 'result']) {
        // result için aşama tanınmaz: yoksa "<Aşama>yı bitirdi" olurdu.
        final a = activityText(ev(type, '', stage: 'merge'));
        expect(a.kind, ActivityKind.raw, reason: type);
        expect(a.arg, isNotNull, reason: type);
        expect(a.arg, isNotEmpty, reason: type);
      }
      expect(activityText(ev('tool', '   ')).arg, isNotEmpty);
    });

    test('çok uzun metin 80 karakteri aşmaz', () {
      final long = 'x' * 500;
      for (final type in ['tool', 'message', 'status', 'error', 'xyz']) {
        final a = activityText(ev(type, long));
        expect(a.kind, ActivityKind.raw, reason: type);
        expect(a.arg!.length, lessThanOrEqualTo(80), reason: type);
        expect(a.arg, startsWith('xxx'));
      }
    });

    test('iki nokta içermeyen tool metni aynen', () {
      final a = activityText(ev('tool', 'Agent'));
      expect(a.kind, ActivityKind.raw);
      expect(a.arg, 'Agent');
    });

    test('argümansız bilinen araç ham kalır', () {
      expect(activityText(ev('tool', 'Read')).kind, ActivityKind.raw);
      expect(activityText(ev('tool', 'Read: ')).kind, ActivityKind.raw);
      expect(activityText(ev('tool', 'WebFetch: ')).kind, ActivityKind.raw);
    });

    test('bilinmeyen olay türü ham', () {
      final a = activityText(ev('xyz', 'bir şey'));
      expect(a.kind, ActivityKind.raw);
      expect(a.arg, 'bir şey');
    });
  });
}
