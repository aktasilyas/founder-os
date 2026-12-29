import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/decision_options.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_notice.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  test('directionText: iki yönün ikisi Türkçe yazılır', () {
    expect(
      {for (final d in Direction.values) d: directionText(l, d)},
      {Direction.higherIsBetter: 'Yüksek', Direction.lowerIsBetter: 'Düşük'},
    );
  });

  group('experimentTag', () {
    final deadline = DateTime.utc(2026, 12, 30);
    final lastMoment = DateTime.utc(2026, 12, 30, 23, 59, 59);

    Experiment experiment(
      Direction direction, {
      double? value,
      ResultSource? source,
    }) {
      final higher = direction == Direction.higherIsBetter;
      return Experiment(
        id: 'e1',
        hypothesisId: 'h1',
        method: 'Görüşme',
        metric: 'Ödeme sözü',
        unit: 'kişi',
        direction: direction,
        successValue: higher ? 10 : 3,
        stopValue: higher ? 3 : 10,
        deadline: deadline,
        createdAt: DateTime.utc(2026, 12, 28),
        resultValue: value,
        resultSource: source,
        resultRecordedAt: value == null ? null : DateTime.utc(2026, 12, 29),
      );
    }

    const success = ('Başarılı', StatusTone.go);
    const synthetic = ('Başarılı, gerçek değil', StatusTone.neutral);
    const unknown = ('Başarılı, kaynağı bilinmiyor', StatusTone.neutral);
    const failed = ('Başarısız', StatusTone.noGo);
    const between = ('Belirsiz', StatusTone.hold);

    for (final (direction, atSuccess, atStop) in [
      (Direction.higherIsBetter, 10.0, 3.0),
      (Direction.lowerIsBetter, 3.0, 10.0),
    ]) {
      for (final (value, source, expected) in [
        (atSuccess, ResultSource.real, success),
        (atSuccess, ResultSource.synthetic, synthetic),
        (atSuccess, ResultSource.unknown, unknown),
        (atSuccess, null, unknown),
        for (final source in ResultSource.values) ...[
          (atStop, source, failed),
          (5.0, source, between),
        ],
      ]) {
        test('${direction.json}, $value, ${source?.json}: ${expected.$1}', () {
          final e = experiment(direction, value: value, source: source);
          expect(experimentTag(l, e, lastMoment), expected);
          // Sonuç yazıldıysa süre etiketi değiştirmez.
          expect(experimentTag(l, e, DateTime.utc(2027, 2)), expected);
        });
      }
    }

    test('sonuç yokken son günün sonuna dek sürer, ertesi UTC günü geçer', () {
      final e = experiment(Direction.higherIsBetter);
      expect(experimentTag(l, e, lastMoment), ('Sürüyor', StatusTone.research));
      expect(experimentTag(l, e, DateTime.utc(2026, 12, 31)), (
        'Süresi geçti',
        StatusTone.hold,
      ));
    });
  });

  group('experimentTag, karar verilmiş', () {
    Experiment experiment(double? value) => Experiment(
      id: 'e1',
      hypothesisId: 'h1',
      method: 'Görüşme',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 3,
      deadline: DateTime.utc(2026, 12, 30),
      createdAt: DateTime.utc(2026, 12, 28),
      resultValue: value,
      resultSource: value == null ? null : ResultSource.real,
      resultRecordedAt: value == null ? null : DateTime.utc(2026, 12, 29),
    );
    const expected = {
      Decision.go: ('Devam', StatusTone.go),
      Decision.pivot: ('Pivot', StatusTone.neutral),
      Decision.stop: ('Bırak', StatusTone.noGo),
      Decision.riskProceed: ('Riskle ilerle', StatusTone.hold),
    };

    test('dört kararın dördü de beklenir', () {
      expect(expected.keys, Decision.values);
    });

    for (final MapEntry(key: decision, value: tag) in expected.entries) {
      test('${tag.$1}: sonuç ve süre etiketi değiştirmez', () {
        for (final (name, value, now) in [
          ('başarılı', 10.0, DateTime.utc(2026, 12, 29)),
          ('başarısız', 3.0, DateTime.utc(2026, 12, 29)),
          ('sonuçsuz', null, DateTime.utc(2026, 12, 29)),
          ('süresi geçmiş', null, DateTime.utc(2027, 2)),
        ]) {
          expect(
            experimentTag(l, experiment(value), now, decision: decision),
            tag,
            reason: name,
          );
        }
      });
    }
  });

  test('experimentDecisionText: dört kararın dördü Türkçe yazılır', () {
    expect(
      {for (final d in Decision.values) d: experimentDecisionText(l, d)},
      {
        Decision.go: 'Devam',
        Decision.pivot: 'Pivot',
        Decision.stop: 'Bırak',
        Decision.riskProceed: 'Riskle ilerle',
      },
    );
  });

  test('karar açıklamaları', () {
    expect(
      {
        for (final d in Decision.values)
          d: l.experimentDecisionDescription(d.json),
      },
      {
        Decision.go: 'Gerçek sonuç eşiği geçti ve kanıtla destekleniyor.',
        Decision.pivot: 'Bu hipotezi bırakıp yenisini yaz.',
        Decision.stop: "Bu hipotezin peşini bırak. Fikir Go'da kalır.",
        Decision.riskProceed:
            'Doğrulanmadan ilerle. Doğrulanmış sayılmaz; bu deneyde sonradan '
            'Devam seçilemez.',
      },
    );
  });

  test('karar metinleri', () {
    final cases = <(String, String)>[
      (l.experimentDecisionEvent('Bırak'), 'Deney kararı: Bırak'),
      (l.experimentDecisionTitle, 'Deney kararı'),
      (l.experimentDecisionNeedsResult, 'Önce sonucu yaz.'),
      (
        l.experimentDecisionBelowThreshold,
        'Sonuç başarı eşiğini karşılamıyor.',
      ),
      (l.experimentDecisionNotReal, 'Sonuç gerçek olarak işaretlenmemiş.'),
      (
        l.experimentDecisionStopLocked,
        'Sonuç yazılınca ya da son gün geçince açılır.',
      ),
      (l.experimentDecisionPivotTitle, 'Yeni hipotez'),
      (l.experimentDecisionImmutable, 'Karar bir kez verilir, değişmez.'),
      (
        l.experimentDecisionScopeNote,
        'Bu karar deney içindir. Fikrin Go kararını değiştirmez ve ticari '
            'onay değildir.',
      ),
      (l.experimentDecisionExists, 'Bu deneyin kararı zaten verilmiş.'),
      (l.experimentDecisionNotAllowed, 'Bu karar şu an verilemiyor.'),
    ];
    for (final (actual, expected) in cases) {
      expect(actual, expected);
    }
  });

  test('decisionBlockText: yedi nedenin yedisi Türkçe yazılır', () {
    expect(
      {for (final b in DecisionBlock.values) b: decisionBlockText(l, b)},
      {
        DecisionBlock.clock:
            'Telefonun saati deneyin kaydından geri. Saati düzelt.',
        DecisionBlock.noResult: 'Önce sonucu yaz.',
        DecisionBlock.belowThreshold: 'Sonuç başarı eşiğini karşılamıyor.',
        DecisionBlock.notReal: 'Sonuç gerçek olarak işaretlenmemiş.',
        DecisionBlock.ideaNotGo: 'Fikir artık Go durumunda değil.',
        DecisionBlock.noEvidence: 'Uygun kanıt yok.',
        DecisionBlock.notDue: 'Sonuç yazılınca ya da son gün geçince açılır.',
      },
    );
  });

  test('deney açma metinleri', () {
    final cases = <(String, String)>[
      (l.experimentSheetTitle, 'Deney aç'),
      (l.experimentMethodLabel, 'Yöntem'),
      (l.experimentMethodHint, 'Nasıl deneyeceksin?'),
      (l.experimentMetricLabel, 'Ölçüt'),
      (l.experimentMetricHint, 'Neyi sayacaksın?'),
      (l.experimentUnitLabel, 'Birim'),
      (l.experimentUnitHint, 'kişi, TL, %'),
      (l.experimentDirectionLegend, 'Hangisi iyi?'),
      (l.experimentSuccessLabel, 'Başarı eşiği'),
      (l.experimentStopLabel, 'Bırakma eşiği'),
      (l.experimentDeadlineLabel, 'Son gün'),
      (l.experimentDeadlinePick, 'Gün seç'),
      (
        l.experimentImmutable,
        'Ölçüt, eşikler ve son gün kaydedilince değişmez.',
      ),
      (l.experimentSubmit, 'Deneyi başlat'),
      (
        l.experimentTextInvalid(
          l.experimentMethodLabel,
          experimentMethodMaxLength,
        ),
        'Yöntem 1–280 karakter olmalı; denetim karakteri içeremez.',
      ),
      (
        l.experimentTextInvalid(l.experimentUnitLabel, experimentUnitMaxLength),
        'Birim 1–40 karakter olmalı; denetim karakteri içeremez.',
      ),
      (
        l.experimentNumberInvalid,
        'Geçerli bir sayı yaz; ondalık için virgül kullan, nokta kullanma.',
      ),
      (l.experimentStopInvalid, 'Bırakma eşiği başarı eşiğinden kötü olmalı.'),
      (l.experimentDeadlineInvalid, 'Son gün bugünden önce olamaz.'),
    ];
    for (final (actual, expected) in cases) {
      expect(actual, expected);
    }
  });

  test('resultSourceText: üç kaynak türünün üçü Türkçe yazılır', () {
    expect(
      {for (final s in ResultSource.values) s: resultSourceText(l, s)},
      {
        ResultSource.real: 'Gerçek',
        ResultSource.synthetic: 'Sentetik',
        ResultSource.unknown: 'Bilinmiyor',
      },
    );
  });

  test('sonuç metinleri', () {
    final cases = <(String, String)>[
      (l.experimentResultLine('12,5', 'kişi'), 'Sonuç: 12,5 kişi'),
      (l.experimentResultSourceLine('Gerçek'), 'Kaynak: Gerçek'),
      (l.experimentResultTitle, 'Sonucu yaz'),
      (l.experimentResultValueLabel, 'Değer'),
      (l.experimentResultSourceLegend, 'Sonuç nereden?'),
      (l.experimentResultRefOptional, 'Kaynak (isteğe bağlı)'),
      (l.experimentResultRefHint, 'Adres ya da not'),
      (
        l.experimentResultRealNote,
        'Gerçek, senin beyanındır; uygulama doğrulamaz.',
      ),
      (l.experimentResultRefRequired, 'Gerçek sonuç için kaynak yaz.'),
      (l.experimentResultImmutable, 'Sonuç bir kez yazılır, değişmez.'),
      (l.experimentResultSubmit, 'Sonucu kaydet'),
      (l.experimentResultExists, 'Bu deneyin sonucu zaten yazılmış.'),
      (
        l.experimentResultClockInvalid,
        'Telefonun saati deneyin kaydından geri. Saati düzelt.',
      ),
    ];
    for (final (actual, expected) in cases) {
      expect(actual, expected);
    }
  });

  group('experimentNoticeText', () {
    RecordNotice record(
      NoticeKind kind, {
      String statement = 'Ajanslar öder',
      double? value,
      int remaining = 0,
    }) => RecordNotice(
      kind: kind,
      hypothesis: Hypothesis(
        id: 'h1',
        ideaId: 'i1',
        kind: HypothesisKind.icp,
        statement: statement,
        createdAt: DateTime.utc(2026, 12, 27),
      ),
      experiment: kind == NoticeKind.untested
          ? null
          : Experiment(
              id: 'e1',
              hypothesisId: 'h1',
              method: 'Görüşme',
              metric: 'Ödeme sözü',
              unit: 'kişi',
              direction: Direction.higherIsBetter,
              successValue: 10,
              stopValue: 3,
              deadline: DateTime.utc(2026, 12, 30),
              createdAt: DateTime.utc(2026, 12, 28),
              resultValue: value,
              resultSource: value == null ? null : ResultSource.real,
              resultRecordedAt: value == null
                  ? null
                  : DateTime.utc(2026, 12, 29),
            ),
      remaining: remaining,
    );

    const expected = {
      NoticeKind.stopped: (
        'Bu deneyde bırakma kararı verdin: “Ajanslar öder”.',
        StatusTone.noGo,
      ),
      NoticeKind.failed: ('Deney başarısız: “Ajanslar öder”.', StatusTone.noGo),
      NoticeKind.inconclusive: (
        'Deneyin sonucu belirsiz: “Ajanslar öder”.',
        StatusTone.hold,
      ),
      NoticeKind.overdue: (
        'Deneyin süresi geçti, sonucu yazılmadı: “Ajanslar öder”.',
        StatusTone.hold,
      ),
      NoticeKind.unverifiedSuccess: (
        'Deney eşiği geçti ama sonucun gerçek olduğu yazılmadı: '
            '“Ajanslar öder”.',
        StatusTone.hold,
      ),
      NoticeKind.riskAccepted: (
        'Riskle ilerleme kararı verdin; hipotez doğrulanmadı: '
            '“Ajanslar öder”.',
        StatusTone.hold,
      ),
      NoticeKind.untested: (
        'Bu hipotez henüz denenmedi: “Ajanslar öder”.',
        StatusTone.hold,
      ),
      NoticeKind.running: (
        'Deney sürüyor, son gün 30 Aralık 2026: “Ajanslar öder”.',
        StatusTone.research,
      ),
      NoticeKind.succeeded: (
        'Deney başarılı, kararını bekliyor: “Ajanslar öder”.',
        StatusTone.research,
      ),
      NoticeKind.pivoted: (
        'Pivot kararı verdin: “Ajanslar öder”.',
        StatusTone.neutral,
      ),
      NoticeKind.continued: (
        'Deney hipotezi destekledi, devam kararı verdin: “Ajanslar öder”.',
        StatusTone.go,
      ),
    };

    test('on bir türün on biri de beklenir', () {
      expect(expected.keys, NoticeKind.values);
    });

    for (final MapEntry(key: kind, value: notice) in expected.entries) {
      test('${kind.name}: cümle ve ton', () {
        expect(experimentNoticeText(l, record(kind)), notice);
      });
    }

    test('hipotez yok', () {
      expect(experimentNoticeText(l, const NoHypothesisNotice()), (
        'Bu fikir için deney yapılmadı.',
        StatusTone.hold,
      ));
    });

    test('okuma hatası', () {
      expect(experimentNoticeLoadFailed(l), (
        'Deneyler yüklenemedi; sonucu görmeden ilerliyorsun.',
        StatusTone.hold,
      ));
    });

    test('go tonu yalnız "Devam" kararındadır', () {
      expect(
        [
          for (final k in NoticeKind.values)
            if (experimentNoticeText(l, record(k)).$2 == StatusTone.go) k,
        ],
        [NoticeKind.continued],
      );
    });

    test('gerçek olduğu yazılmamış sonuca "başarılı" denmez', () {
      final (text, _) = experimentNoticeText(
        l,
        record(NoticeKind.unverifiedSuccess, value: 10),
      );
      expect(text.toLowerCase(), isNot(contains('başarılı')));
    });

    final risk = expected[NoticeKind.riskAccepted]!.$1;
    for (final (name, value, suffix) in [
      ('başarısız', 3.0, ' Sonuç başarısız.'),
      ('yok', null, ''),
      ('belirsiz', 5.0, ''),
      ('başarılı', 10.0, ''),
    ]) {
      test('riskle ilerle, sonuç $name', () {
        final notice = record(NoticeKind.riskAccepted, value: value);
        expect(experimentNoticeText(l, notice).$1, '$risk$suffix');
      });
    }

    test('sonuç eki yalnız "Riskle ilerle" kararındadır', () {
      for (final k in [NoticeKind.stopped, NoticeKind.failed]) {
        expect(
          experimentNoticeText(l, record(k, value: 3)).$1,
          expected[k]!.$1,
        );
      }
    });

    for (final (remaining, suffix) in [
      (0, ''),
      (1, ' Deney bölümünde 1 kayıt daha var.'),
      (12, ' Deney bölümünde 12 kayıt daha var.'),
    ]) {
      test('kalan kayıt $remaining', () {
        final notice = record(NoticeKind.failed, remaining: remaining);
        expect(
          experimentNoticeText(l, notice).$1,
          'Deney başarısız: “Ajanslar öder”.$suffix',
        );
      });
    }

    test('sonuç eki kalan kayıttan önce gelir', () {
      final notice = record(NoticeKind.riskAccepted, value: 3, remaining: 2);
      expect(
        experimentNoticeText(l, notice).$1,
        '$risk Sonuç başarısız. Deney bölümünde 2 kayıt daha var.',
      );
    });

    for (final (name, statement, written) in [
      ('60 birim kırpılmaz', 'a' * 60, 'a' * 60),
      ('61 birim kırpılır', 'a' * 61, '${'a' * 59}…'),
      ('emoji bölünmez', '${'a' * 58}😀bb', '${'a' * 58}…'),
      ('satır sonu boşluk olur', ' Ajanslar\n\n  öder\t', 'Ajanslar öder'),
      (
        'boşluklar kırpmadan önce iner',
        '${'a' * 30}${' ' * 10}${'b' * 29}',
        '${'a' * 30} ${'b' * 29}',
      ),
    ]) {
      test('hipotez: $name', () {
        final notice = record(NoticeKind.failed, statement: statement);
        expect(
          experimentNoticeText(l, notice).$1,
          'Deney başarısız: “$written”.',
        );
      });
    }
  });
}
