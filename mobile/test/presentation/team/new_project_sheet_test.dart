import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';

const _exists = Rejected(
  'Bu kimlikle bir proje zaten var.',
  rule: 'projectIdTaken',
);
const _limit = Rejected(
  'En çok 2 aktif proje olabilir.',
  rule: 'activeProjects',
  activeNames: ['Not Defteri', 'Sayaç'],
);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  final name = find.byKey(const ValueKey('new-project-name'));
  final idea = find.byKey(const ValueKey('new-project-idea'));
  final submit = find.byKey(const ValueKey('new-project-submit'));

  Future<AppHarness> open(WidgetTester t) async {
    final h = AppHarness(DateTime.utc(2026, 11, 25, 15));
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, l.projectsNew));
    await t.pumpAndSettle();
    return h;
  }

  Future<void> fill(WidgetTester t, String n, String i) async {
    await t.enterText(name, n);
    await t.enterText(idea, i);
    await t.pumpAndSettle();
  }

  bool enabled(WidgetTester t) =>
      t
          .widget<FilledButton>(
            find.descendant(of: submit, matching: find.byType(FilledButton)),
          )
          .onPressed !=
      null;

  final location = routerLocation;

  testWidgets('alanlar boşken düğme pasif; ikisi dolunca etkin', (t) async {
    final h = await open(t);
    expect(enabled(t), isFalse);
    await t.enterText(name, 'Not Defteri');
    await t.pumpAndSettle();
    expect(enabled(t), isFalse);
    await t.enterText(idea, 'Basit not defteri');
    await t.pumpAndSettle();
    expect(enabled(t), isTrue);
    await h.dispose(t);
  });

  testWidgets('sayaç 0 / 8000 ve fikir 8000 ile sınırlı', (t) async {
    final h = await open(t);
    expect(find.text('0 / 8000'), findsOneWidget);
    await t.enterText(idea, 'x' * 9000);
    await t.pumpAndSettle();
    expect(find.text('8000 / 8000'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('ad en çok 80 karakter', (t) async {
    final h = await open(t);
    await t.enterText(name, 'a' * 120);
    await t.pumpAndSettle();
    expect(t.widget<TextField>(name).controller!.text.length, 80);
    await h.dispose(t);
  });

  testWidgets(
    'gönderilen id projectSlug(ad); başarıda sayfa kapanır, detaya gider',
    (t) async {
      final h = await open(t);
      await fill(t, 'Çiğ Köfte Sipariş!', 'Fikir metni');
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.createCalls, [
        ('cig-kofte-siparis', 'Çiğ Köfte Sipariş!', 'Fikir metni', null),
      ]);
      expect(name, findsNothing);
      expect(location(t), '/proje/cig-kofte-siparis');
      await h.dispose(t);
    },
  );

  testWidgets('kimlik çakışırsa -2, -3 ile yeniden dener', (t) async {
    final h = await open(t);
    h.team.createFailures.addAll([_exists, _exists]);
    await fill(t, 'Not Defteri', 'Fikir');
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(h.team.createCalls.map((c) => c.$1), [
      'not-defteri',
      'not-defteri-2',
      'not-defteri-3',
    ]);
    expect(location(t), '/proje/not-defteri-3');
    await h.dispose(t);
  });

  testWidgets('çakışma 5 denemeden sonra bırakılır, ileti alan altında', (
    t,
  ) async {
    final h = await open(t);
    h.team.createFailures.addAll(List.filled(9, _exists));
    await fill(t, 'Not Defteri', 'Fikir');
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(h.team.createCalls, hasLength(5));
    expect(h.team.createCalls.last.$1, 'not-defteri-5');
    expect(find.text('Bu kimlikle bir proje zaten var.'), findsOneWidget);
    expect(name, findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('köprü doğrulama iletisi alan altında; sayfa açık kalır', (
    t,
  ) async {
    final h = await open(t);
    h.team.createFailures.add(const Rejected('Fikir çok kısa.'));
    await fill(t, 'Not Defteri', 'k');
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(find.text('Fikir çok kısa.'), findsOneWidget);
    expect(h.team.createCalls, hasLength(1));
    expect(enabled(t), isTrue);
    await h.dispose(t);
  });

  testWidgets('ulaşılamıyor ve 401 alan altında metin gösterir', (t) async {
    final h = await open(t);
    h.team.createFailures.add(const Unreachable());
    await fill(t, 'Not Defteri', 'Fikir');
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(find.text(l.bridgeUnreachableHint), findsOneWidget);
    h.team.createFailures.add(const Unauthorized());
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(find.text(l.bridgeUnauthorized), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets(
    'sınır: kural sayfası adlarla; gerekçeyle ikinci istek overrideReason taşır',
    (t) async {
      final h = await open(t);
      h.team.createFailures.add(_limit);
      await fill(t, 'Üçüncü', 'Fikir');
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(find.text('En çok 2 aktif proje olabilir.'), findsOneWidget);
      expect(find.text('Not Defteri'), findsOneWidget);
      expect(find.text('Sayaç'), findsOneWidget);
      expect(find.text(l.ruleK2Body), findsNothing);
      final override = find.widgetWithText(FilledButton, l.ruleOverride);
      expect(t.widget<FilledButton>(override).onPressed, isNull);
      expect(h.team.createCalls, hasLength(1));
      await t.enterText(find.byType(TextField).last, 'Acil müşteri işi');
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(override).onPressed, isNotNull);
      await t.tap(override);
      await t.pumpAndSettle();
      expect(h.team.createCalls, hasLength(2));
      expect(h.team.createCalls.last.$1, 'ucuncu');
      expect(h.team.createCalls.last.$4, 'Acil müşteri işi');
      expect(location(t), '/proje/ucuncu');
      await h.dispose(t);
    },
  );

  testWidgets('sınır: Vazgeç ikinci istek göndermez, form açık kalır', (
    t,
  ) async {
    final h = await open(t);
    h.team.createFailures.add(_limit);
    await fill(t, 'Üçüncü', 'Fikir');
    await t.tap(submit);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, l.cancel));
    await t.pumpAndSettle();
    expect(h.team.createCalls, hasLength(1));
    expect(name, findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('çift dokunuşta tek istek gider', (t) async {
    final h = await open(t);
    await fill(t, 'Not Defteri', 'Fikir');
    await t.tap(submit);
    await t.tap(submit, warnIfMissed: false);
    await t.pumpAndSettle();
    expect(h.team.createCalls, hasLength(1));
    await h.dispose(t);
  });

  testWidgets('sayfa: başlık, açıklama, etiketler, avatar satırı ve düğme', (
    t,
  ) async {
    final h = await open(t);
    expect(find.text(l.newProjectIntro), findsOneWidget);
    expect(find.text(l.newProjectName), findsOneWidget);
    expect(find.text(l.newProjectIdea), findsOneWidget);
    expect(find.text(l.newProjectStarts), findsOneWidget);
    final avatars = t.widgetList<AgentAvatar>(
      find.descendant(
        of: find.byKey(const ValueKey('new-project-team')),
        matching: find.byType(AgentAvatar),
      ),
    );
    expect(avatars.map((a) => a.agent), [
      'arastirmaci',
      'sef',
      'gelistirici',
      'inceleyici',
    ]);
    expect(avatars.every((a) => a.size == 26), isTrue);
    expect(find.text(l.newProjectSubmit), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('çakışma yalnız rule: projectIdTaken ile tanınır', (t) async {
    final h = await open(t);
    h.team.createFailures.add(
      const Rejected('Tamamen başka bir metin.', rule: 'projectIdTaken'),
    );
    await fill(t, 'Not Defteri', 'Fikir');
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(h.team.createCalls.map((c) => c.$1), [
      'not-defteri',
      'not-defteri-2',
    ]);
    await h.dispose(t);
  });

  testWidgets('aynı iletiyi kodsuz taşıyan ret çakışma sayılmaz', (t) async {
    final h = await open(t);
    h.team.createFailures.add(
      const Rejected('Bu kimlikle bir proje zaten var.'),
    );
    await fill(t, 'Not Defteri', 'Fikir');
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(h.team.createCalls, hasLength(1));
    expect(find.text('Bu kimlikle bir proje zaten var.'), findsOneWidget);
    await h.dispose(t);
  });

  group('ideaHasProject (RADAR-2b)', () {
    const message = 'Bu fikirden açılmış bir proje var.';

    testWidgets('projectId varsa sayfa kapanır, o proje açılır, ikinci istek '
        'gitmez', (t) async {
      final h = await open(t);
      h.team.createFailures.add(
        const Rejected(message, rule: 'ideaHasProject', projectId: 'kalem'),
      );
      await fill(t, 'Kalem', 'Fikir');
      final listsBefore = h.team.listCalls;
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.createCalls, hasLength(1));
      expect(name, findsNothing);
      expect(location(t), '/proje/kalem');
      // Liste yenilendi.
      expect(h.team.listCalls, greaterThan(listsBefore));
      await h.dispose(t);
    });

    testWidgets('özel karakterli kimlik güvenle kodlanır', (t) async {
      const odd = 'a b/ç?#%';
      final h = await open(t);
      h.team.createFailures.add(
        const Rejected(message, rule: 'ideaHasProject', projectId: odd),
      );
      await fill(t, 'Kalem', 'Fikir');
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.createCalls, hasLength(1));
      expect(location(t), '/proje/${Uri.encodeComponent(odd)}');
      expect(
        t
            .widget<ProjectDetailScreen>(find.byType(ProjectDetailScreen))
            .projectId,
        odd,
      );
      await h.dispose(t);
    });

    for (final (label, pid) in [
      ('yoksa', null),
      ('boşsa', ''),
      ('yalnız boşluksa', '  '),
    ]) {
      testWidgets('projectId $label yönlendirme yok, ileti görünür, ikinci '
          'istek gitmez', (t) async {
        final h = await open(t);
        h.team.createFailures.add(
          Rejected(message, rule: 'ideaHasProject', projectId: pid),
        );
        await fill(t, 'Kalem', 'Fikir');
        await t.tap(submit);
        await t.pumpAndSettle();
        expect(h.team.createCalls, hasLength(1));
        expect(find.text(message), findsOneWidget);
        expect(name, findsOneWidget);
        expect(location(t), isNot(startsWith('/proje/')));
        await h.dispose(t);
      });
    }

    testWidgets('proje ekranından açılan sayfa sourceIdeaId göndermez', (
      t,
    ) async {
      final h = await open(t);
      await fill(t, 'Kalem', 'Fikir');
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.createSourceIds, [null]);
      await h.dispose(t);
    });
  });
}
