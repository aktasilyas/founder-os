/// Saat kaynağı. Alanı saf tutmak için zaman dışarıdan verilir; UTC döner.
abstract interface class Clock {
  DateTime now();
}
