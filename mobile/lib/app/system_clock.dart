import 'package:founder_os/domain/common/clock.dart';

/// Gerçek saat; uygulamada tek `DateTime.now()` buradadır.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}
