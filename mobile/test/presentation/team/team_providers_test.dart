import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

import '../../support/fake_team.dart';

/// `activeProjectLimit` okuması hata veren kapı.
class _FailingLimitGateway extends FakeTeamGateway {
  @override
  Future<int?> activeProjectLimit() async {
    limitCalls++;
    throw const TeamException(Unreachable());
  }
}

void main() {
  // Köprü okumaları kendiliğinden yeniden denenmez: hata hemen görünür,
  // kullanıcı "Yeniden dene"ye basmadan ikinci istek gitmez.
  testWidgets('projectsProvider: hata hemen görünür, yeniden denemez', (
    t,
  ) async {
    final team = FakeTeamGateway()..listFailure = const Unreachable();
    final container = ProviderContainer(
      overrides: [teamGatewayProvider.overrideWithValue(team)],
    );
    final sub = container.listen(projectsProvider, (_, _) {});

    await t.pump();
    expect(team.listCalls, 1);
    final value = container.read(projectsProvider);
    expect(value, isA<AsyncError<Object?>>());
    expect(value.isLoading, isFalse);

    await t.pump(const Duration(minutes: 2));
    expect(team.listCalls, 1);
    expect(container.read(projectsProvider), isA<AsyncError<Object?>>());

    container.invalidate(projectsProvider);
    container.read(projectsProvider);
    await t.pump();
    expect(team.listCalls, 2);
    sub.close();
    container.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'activeProjectLimitProvider: hata hemen görünür, yeniden denemez',
    (t) async {
      final team = _FailingLimitGateway();
      final container = ProviderContainer(
        overrides: [teamGatewayProvider.overrideWithValue(team)],
      );
      final sub = container.listen(activeProjectLimitProvider, (_, _) {});

      await t.pump();
      expect(team.limitCalls, 1);
      final value = container.read(activeProjectLimitProvider);
      expect(value, isA<AsyncError<Object?>>());
      expect(value.isLoading, isFalse);

      await t.pump(const Duration(minutes: 2));
      expect(team.limitCalls, 1);

      container.invalidate(activeProjectLimitProvider);
      container.read(activeProjectLimitProvider);
      await t.pump();
      expect(team.limitCalls, 2);
      sub.close();
      container.dispose();
      await t.pump(const Duration(seconds: 1));
    },
  );
}
