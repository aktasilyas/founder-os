import 'package:founder_os/domain/common/clock.dart';

/// Test saati: elle ilerletilir, UTC döner.
class FixedClock implements Clock {
  FixedClock(DateTime start) : _now = start.toUtc();

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration d) => _now = _now.add(d);
}
