/// `GET /api/digest` gövdesi (F1-2 sözleşmesi); alanlar tek tek bozulabilir.
Map<String, Object?> digestJson({
  Object? since = 1764374400000,
  Object? until = 1764460800000,
  Object? done = 3,
  Object? waitingGate = 1,
  Object? failed = 0,
  Object? activeProjects = 2,
  Object? goals = const {'day': 1, 'week': 2, 'month': 0, 'quarter': 1},
  Object? lines = const ['3 iş bitti.', '1 iş kararını bekliyor.'],
}) => {
  'since': since,
  'until': until,
  'done': done,
  'waitingGate': waitingGate,
  'failed': failed,
  'activeProjects': activeProjects,
  'goals': goals,
  'lines': lines,
};
