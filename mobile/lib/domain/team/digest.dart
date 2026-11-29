/// Özetteki satırların üst sınırı (F1-2 sözleşmesi).
const digestLinesMax = 5;

/// Köprünün son 24 saat özeti (`GET /api/digest`, F1-2 sözleşmesi).
/// Telefonda saklanmaz; satırlar köprüden geldiği gibi gösterilir.
class Digest {
  const Digest({
    required this.since,
    required this.until,
    required this.done,
    required this.waitingGate,
    required this.failed,
    required this.activeProjects,
    required this.goals,
    required this.lines,
  });

  final DateTime since;
  final DateTime until;

  /// Pencere içinde biten işler.
  final int done;

  /// Şu an kapıda bekleyen işler.
  final int waitingGate;

  /// Pencere içinde düşen işler.
  final int failed;

  /// Arşivlenmemiş ve durdurulmamış projeler.
  final int activeProjects;

  /// Ufuk başına etkin hedef sayısı. Kartta gösterilmez (Hedefler bölümü
  /// gösterir); sözleşmeye uyum için çözülür.
  final DigestGoals goals;

  /// Köprünün ürettiği satırlar, sırasıyla; en çok [digestLinesMax].
  final List<String> lines;
}

class DigestGoals {
  const DigestGoals({
    required this.day,
    required this.week,
    required this.month,
    required this.quarter,
  });

  final int day;
  final int week;
  final int month;
  final int quarter;
}

/// Özet gövdesi. Eksik ya da yanlış türde alan, negatif sayı ve
/// [digestLinesMax]'tan fazla satır `FormatException` atar.
Digest decodeDigest(Object? json) {
  if (json is! Map<String, Object?>) {
    throw const FormatException('Nesne bekleniyordu.');
  }
  final goals = json['goals'];
  if (goals is! Map<String, Object?>) {
    throw const FormatException('Alan eksik ya da geçersiz: goals');
  }
  final lines = json['lines'];
  if (lines is! List<Object?> || lines.length > digestLinesMax) {
    throw const FormatException('Alan eksik ya da geçersiz: lines');
  }
  return Digest(
    since: _millis(json, 'since'),
    until: _millis(json, 'until'),
    done: _count(json, 'done'),
    waitingGate: _count(json, 'waitingGate'),
    failed: _count(json, 'failed'),
    activeProjects: _count(json, 'activeProjects'),
    goals: DigestGoals(
      day: _count(goals, 'day'),
      week: _count(goals, 'week'),
      month: _count(goals, 'month'),
      quarter: _count(goals, 'quarter'),
    ),
    lines: [
      for (final line in lines)
        if (line is String && line.trim().isNotEmpty)
          line
        else
          throw const FormatException('Satır metin değil.'),
    ],
  );
}

int _count(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int || value < 0) {
    throw FormatException('Alan eksik ya da geçersiz: $key');
  }
  return value;
}

DateTime _millis(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Alan eksik ya da geçersiz: $key');
  return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
}
