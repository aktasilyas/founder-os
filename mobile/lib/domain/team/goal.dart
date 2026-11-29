/// Hedefin ufku. Sıra köprünün liste sırasıdır (F1-1 sözleşmesi); köprünün
/// bilmediğimiz bir değeri `unknown` olur ve ekranda gösterilmez.
enum GoalHorizon { day, week, month, quarter, unknown }

/// Ekranda gösterilen ufuklar, sırasıyla.
const goalHorizons = [
  GoalHorizon.day,
  GoalHorizon.week,
  GoalHorizon.month,
  GoalHorizon.quarter,
];

/// Başlığın üst sınırı (köprü kırptıktan sonra 1–120 karakter ister).
const goalTitleMax = 120;

/// Köprüdeki hedef kaydı (`GET /api/goals`). Telefonda saklanmaz.
class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.horizon,
    required this.createdAt,
    this.archivedAt,
  });

  final String id;
  final String title;
  final GoalHorizon horizon;
  final DateTime createdAt;
  final DateTime? archivedAt;
}

/// Tek hedef. Eksik ya da yanlış türde zorunlu alan `FormatException` atar;
/// bilinmeyen ufuk `unknown` olur (`team_decoding.dart` ile aynı kural).
Goal decodeGoal(Map<String, Object?> json) => Goal(
  id: _string(json, 'id'),
  title: _string(json, 'title'),
  horizon: _horizon(json['horizon']),
  createdAt: _millis(json, 'createdAt'),
  archivedAt: json['archivedAt'] == null ? null : _millis(json, 'archivedAt'),
);

/// `{"goals": [Goal]}` gövdesi.
List<Goal> decodeGoalList(Object? json) {
  if (json is! Map<String, Object?>) {
    throw const FormatException('Nesne bekleniyordu.');
  }
  final goals = json['goals'];
  if (goals is! List<Object?>) {
    throw const FormatException('Alan eksik ya da geçersiz: goals');
  }
  return [
    for (final item in goals)
      if (item is Map<String, Object?>)
        decodeGoal(item)
      else
        throw const FormatException('Liste öğesi nesne değil.'),
  ];
}

/// Etkin hedefler ufka göre gruplu; her grup `createdAt` artan. Arşivli ve
/// ufku bilinmeyen hedefler düşer, boş ufuk grubu yer almaz.
List<(GoalHorizon, List<Goal>)> groupGoals(List<Goal> goals) => [
  for (final h in goalHorizons)
    if (goals.any((g) => g.horizon == h && g.archivedAt == null))
      (
        h,
        goals.where((g) => g.horizon == h && g.archivedAt == null).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      ),
];

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('Alan eksik ya da geçersiz: $key');
  }
  return value;
}

DateTime _millis(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Alan eksik ya da geçersiz: $key');
  return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
}

GoalHorizon _horizon(Object? raw) {
  for (final h in goalHorizons) {
    if (h.name == raw) return h;
  }
  return GoalHorizon.unknown;
}
