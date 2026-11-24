import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';

import '../../support/fixed_clock.dart';

void main() {
  testWidgets('nowProvider ön plana dönüşte yeni değer yayar', (tester) async {
    final clock = FixedClock(DateTime.utc(2026, 12, 1, 12));
    final container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(clock)],
    );
    final sub = container.listen(nowProvider, (_, _) {});
    await tester.pump();
    expect(sub.read().value, DateTime.utc(2026, 12, 1, 12));

    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clock.advance(const Duration(hours: 2));
    // Dakika tikini beklemeden: yalnızca ön plana dönüş.
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(sub.read().value, DateTime.utc(2026, 12, 1, 14));

    sub.close();
    container.dispose();
  });
}
