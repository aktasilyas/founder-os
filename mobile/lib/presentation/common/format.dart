import 'package:intl/intl.dart';

const _locale = 'tr';

/// "Salı, 24 Kasım" (yerel saat).
String dayHeader(DateTime utc) =>
    DateFormat('EEEE, d MMMM', _locale).format(utc.toLocal());

/// "20:05" (yerel saat).
String clockTime(DateTime utc) =>
    DateFormat('HH:mm', _locale).format(utc.toLocal());

/// "24 Kasım 2026" (yerel saat).
String shortDate(DateTime utc) =>
    DateFormat('d MMMM y', _locale).format(utc.toLocal());

/// Yalnızca gün olan tarih: UTC gün bileşenleri olduğu gibi yazılır.
String utcDate(DateTime utcDate) {
  final d = utcDate.toUtc();
  return DateFormat(
    'd MMMM y',
    _locale,
  ).format(DateTime(d.year, d.month, d.day));
}

/// "23 Kasım 09:05" (yerel saat).
String dayTime(DateTime utc) =>
    DateFormat('d MMMM HH:mm', _locale).format(utc.toLocal());

/// İki an yerel saatte aynı günde mi.
bool sameLocalDay(DateTime a, DateTime b) {
  final x = a.toLocal();
  final y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
