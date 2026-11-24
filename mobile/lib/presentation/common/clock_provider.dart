import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/common/clock.dart';

/// Saat kaynağı; `app/bootstrap.dart` ya da testler override eder.
final clockProvider = Provider<Clock>(
  (ref) => throw UnimplementedError('clockProvider override edilmedi'),
);
