import 'package:meta/meta.dart';

import 'package:founder_os/domain/common/text_rules.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';

// Hipotez ve deney (BETA-B1). Doğrulama adayı (`go`) fikir hipotez taşır;
// her hipotez deneylerle sınanır. Deneyin ölçütü, birimi, yönü ve eşikleri
// deneyden önce yazılır ve değişmez; sonuç bir kez, sayı ve kaynakla yazılır.
// Bu dosya değerlendirme yapmaz (GO/PIVOT/STOP B2'dedir).

/// Hipotez cümlesinin en çok uzunluğu (kırpılmış, karakter).
const int hypothesisStatementMaxLength = 280;

/// Deney yönteminin en çok uzunluğu.
const int experimentMethodMaxLength = 280;

/// Ölçütün en çok uzunluğu.
const int experimentMetricMaxLength = 120;

/// Birimin en çok uzunluğu.
const int experimentUnitMaxLength = 40;

/// Sonuç kaynağının (kanıt etiketinin) en çok uzunluğu.
const int experimentResultRefMaxLength = 500;

/// Sayısal değerlerin mutlak sınırı; şemadaki CHECK ile aynı.
const double experimentValueLimit = 1e15;

const int _dayMillis = 24 * 60 * 60 * 1000;

/// Hipotezin türü.
enum HypothesisKind {
  icp('icp'),
  problem('problem'),
  channel('channel'),
  price('price'),
  willingnessToPay('willingness_to_pay');

  const HypothesisKind(this.json);
  final String json;

  static HypothesisKind fromJson(String value) => values.firstWhere(
    (k) => k.json == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen tür'),
  );
}

/// Ölçütün hangi yönde iyi olduğu.
enum Direction {
  higherIsBetter('higher_is_better'),
  lowerIsBetter('lower_is_better');

  const Direction(this.json);
  final String json;

  static Direction fromJson(String value) => values.firstWhere(
    (d) => d.json == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'Bilinmeyen yön'),
  );
}

/// Sonucun kaynağı. Etiket gerçeklik kanıtı değildir: `real` yalnız
/// kurucunun beyanıdır.
enum ResultSource {
  synthetic('synthetic'),
  real('real'),
  unknown('unknown');

  const ResultSource(this.json);
  final String json;

  static ResultSource fromJson(String value) => values.firstWhere(
    (s) => s.json == value,
    orElse: () =>
        throw ArgumentError.value(value, 'value', 'Bilinmeyen kaynak'),
  );
}

/// Deneyin durumu.
enum ExperimentState { running, overdue, resulted }

/// Değer sonlu ve ±[experimentValueLimit] içinde mi (NaN ve sonsuz değil).
bool isExperimentValue(double v) =>
    v.isFinite && v >= -experimentValueLimit && v <= experimentValueLimit;

/// [t]'nin UTC günü (gece yarısı).
DateTime utcDay(DateTime t) {
  final u = t.toUtc();
  return DateTime.utc(u.year, u.month, u.day);
}

bool _isUtcMidnight(DateTime t) =>
    t.toUtc().microsecondsSinceEpoch % (_dayMillis * 1000) == 0;

String _text(String s, int max, IdeaField field) =>
    trimmedWithin(s, max) ?? (throw ValidationError(field));

// --- Taslaklar ----------------------------------------------------------------

/// Yazılmaya hazır hipotez (kimlik ve zaman depoda verilir).
@immutable
final class HypothesisDraft {
  const HypothesisDraft({required this.kind, required this.statement});

  final HypothesisKind kind;
  final String statement;

  /// Alan kurallarını denetler; geçmezse [ValidationError].
  HypothesisDraft validated() => HypothesisDraft(
    kind: kind,
    statement: _text(
      statement,
      hypothesisStatementMaxLength,
      IdeaField.statement,
    ),
  );
}

/// Yazılmaya hazır deney.
@immutable
final class ExperimentDraft {
  const ExperimentDraft({
    required this.method,
    required this.metric,
    required this.unit,
    required this.direction,
    required this.successValue,
    required this.stopValue,
    required this.deadline,
  });

  final String method;

  /// Ölçülen tek büyüklük.
  final String metric;
  final String unit;
  final Direction direction;
  final double successValue;
  final double stopValue;

  /// UTC gün başı; deneyin son günü.
  final DateTime deadline;

  /// Alan kurallarını [createdAt] anına göre denetler; geçmezse
  /// [ValidationError]. Başarı eşiği yönde durdurma eşiğinden kesin iyi
  /// olmalı (eşit eşik reddedilir). `deadline` UTC gün başı olmalı ve
  /// oluşturma gününden önce olamaz.
  ExperimentDraft validated(DateTime createdAt) {
    final m = _text(method, experimentMethodMaxLength, IdeaField.method);
    final me = _text(metric, experimentMetricMaxLength, IdeaField.metric);
    final u = _text(unit, experimentUnitMaxLength, IdeaField.unit);
    if (!isExperimentValue(successValue)) {
      throw const ValidationError(IdeaField.successValue);
    }
    if (!isExperimentValue(stopValue)) {
      throw const ValidationError(IdeaField.stopValue);
    }
    final ordered = switch (direction) {
      Direction.higherIsBetter => stopValue < successValue,
      Direction.lowerIsBetter => stopValue > successValue,
    };
    if (!ordered) throw const ValidationError(IdeaField.stopValue);
    final d = deadline.toUtc();
    if (!_isUtcMidnight(d) || d.isBefore(utcDay(createdAt))) {
      throw const ValidationError(IdeaField.deadline);
    }
    return ExperimentDraft(
      method: m,
      metric: me,
      unit: u,
      direction: direction,
      successValue: successValue,
      stopValue: stopValue,
      deadline: d,
    );
  }
}

/// Yazılmaya hazır sonuç.
@immutable
final class ResultDraft {
  const ResultDraft({required this.value, required this.source, this.ref});

  /// Deneyin ölçütü ve birimi cinsinden.
  final double value;
  final ResultSource source;

  /// Kaynak ya da kanıt etiketi; `real` için zorunlu.
  final String? ref;

  /// Alan kurallarını denetler; geçmezse [ValidationError]. Kayıt anı
  /// deneyin oluşturulma anından önce olamaz (milisaniye; şemayla aynı).
  ResultDraft validated({
    required DateTime experimentCreatedAt,
    required DateTime recordedAt,
  }) {
    if (!isExperimentValue(value)) {
      throw const ValidationError(IdeaField.resultValue);
    }
    final r = ref;
    final String? trimmed;
    if (r == null) {
      if (source == ResultSource.real) {
        throw const ValidationError(IdeaField.resultRef);
      }
      trimmed = null;
    } else {
      trimmed = _text(r, experimentResultRefMaxLength, IdeaField.resultRef);
    }
    if (recordedAt.millisecondsSinceEpoch <
        experimentCreatedAt.millisecondsSinceEpoch) {
      throw const ValidationError(IdeaField.resultRecordedAt);
    }
    return ResultDraft(value: value, source: source, ref: trimmed);
  }
}

// --- Saklanmış kayıtlar ---------------------------------------------------------

/// Saklanmış hipotez (`hypotheses` satırı).
@immutable
final class Hypothesis {
  const Hypothesis({
    required this.id,
    required this.ideaId,
    required this.kind,
    required this.statement,
    required this.createdAt,
  });

  final String id;
  final String ideaId;
  final HypothesisKind kind;
  final String statement;
  final DateTime createdAt;

  @override
  String toString() => 'Hypothesis($id, ${kind.json})';
}

/// Saklanmış deney (`experiments` satırı).
@immutable
final class Experiment {
  const Experiment({
    required this.id,
    required this.hypothesisId,
    required this.method,
    required this.metric,
    required this.unit,
    required this.direction,
    required this.successValue,
    required this.stopValue,
    required this.deadline,
    required this.createdAt,
    this.resultValue,
    this.resultSource,
    this.resultRef,
    this.resultRecordedAt,
  });

  final String id;
  final String hypothesisId;
  final String method;
  final String metric;
  final String unit;
  final Direction direction;
  final double successValue;
  final double stopValue;
  final DateTime deadline;
  final DateTime createdAt;
  final double? resultValue;
  final ResultSource? resultSource;
  final String? resultRef;
  final DateTime? resultRecordedAt;

  bool get hasResult => resultRecordedAt != null;

  @override
  String toString() =>
      'Experiment($id, ${direction.json}, '
      '${hasResult ? '${resultSource!.json} $resultValue' : 'no result'})';
}

/// Deneyin [now] anındaki durumu: sonuç varsa `resulted`; yoksa [now]'ın UTC
/// günü `deadline`'dan sonraysa `overdue`; değilse `running`.
ExperimentState experimentState(Experiment e, DateTime now) {
  if (e.hasResult) return ExperimentState.resulted;
  return utcDay(now).isAfter(e.deadline)
      ? ExperimentState.overdue
      : ExperimentState.running;
}
