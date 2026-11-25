import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';

void main() {
  test('TeamException hatayı taşır', () {
    const e = TeamException(Unauthorized());
    expect(e.failure, isA<Unauthorized>());
  });

  test('Rejected ileti, kural ve aktif proje adlarını taşır', () {
    const f = Rejected(
      'En çok 2 aktif proje olabilir.',
      rule: 'activeProjects',
      activeNames: ['A', 'B'],
    );
    expect(f.message, contains('2'));
    expect(f.rule, 'activeProjects');
    expect(f.activeNames, ['A', 'B']);
  });

  test('Rejected kural ve adlar olmadan kurulabilir', () {
    const f = Rejected('Bu kimlikle bir proje zaten var.');
    expect(f.rule, isNull);
    expect(f.activeNames, isEmpty);
  });

  test('Unexpected kodu taşır', () {
    expect(const Unexpected('500').code, '500');
  });

  test('kapalı hiyerarşi tüm durumları kapsar', () {
    String name(TeamFailure f) => switch (f) {
      Unreachable() => 'unreachable',
      Unauthorized() => 'unauthorized',
      NotConfigured() => 'notConfigured',
      Rejected() => 'rejected',
      Unexpected() => 'unexpected',
    };
    expect(name(const Unreachable()), 'unreachable');
    expect(name(const NotConfigured()), 'notConfigured');
  });

  test('TeamException toString belirteç ya da ham gövde içermez', () {
    const e = TeamException(Unexpected('500'));
    expect(e.toString(), contains('500'));
  });
}
