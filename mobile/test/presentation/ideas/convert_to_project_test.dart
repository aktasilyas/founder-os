import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/project_seed.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';
import '../../support/router_location.dart';

final _start = DateTime(2026, 11, 28, 12).toUtc();
const _title = 'Kalem SDK';
const _pitch = 'PDF işaretleme paketi.';
const _rationale = 'Orta kesim boş.';
const _summary = 'Orta kesimde fiyatı açık yazan kimse yok.';

final _button = find.byKey(const ValueKey('convert-to-project'));
final _name = find.byKey(const ValueKey('new-project-name'));
final _ideaField = find.byKey(const ValueKey('new-project-idea'));
final _submit = find.byKey(const ValueKey('new-project-submit'));

enum _Brief { none, pending, accepted }

/// Havuza girer, 25 saat sonra araştırmaya alınır; [brief] gelir, sonra
/// [verdict] kararı verilir. Kimliği döner.
Future<String> _decided(
  AppHarness h, {
  Verdict verdict = Verdict.go,
  _Brief brief = _Brief.accepted,
  String title = _title,
}) async {
  final idea = await h.repo.capture(
    title: title,
    pitch: _pitch,
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  if (brief != _Brief.none) {
    final submitted = await h.briefs.submit(
      briefJson(idea.id),
      via: ImportVia.clipboard,
    ) as Submitted;
    if (brief == _Brief.accepted) {
      await h.briefs.accept(submitted.suggestionId);
    }
  }
  await h.repo.decide(
    idea.id,
    verdict: verdict,
    rationale: _rationale,
    rejectedAlternative: verdict == Verdict.go ? 'Önce başka fikir' : null,
    revisitAt: verdict == Verdict.parked ? DateTime.utc(2027, 1, 12) : null,
    overrideReason: 'Test',
  );
  return idea.id;
}

Future<void> _open(WidgetTester t, AppHarness h, String id) async {
  await h.pump(t);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$id'),
  );
  await t.pumpAndSettle();
}

String _text(WidgetTester t, Finder f) =>
    t.widget<TextField>(f).controller!.text;

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('go fikirde düğme sayfayı fikir, gerekçe ve kabul edilmiş '
      'araştırma özetiyle doldurur; 390 px taşmaz', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h);
    await _open(t, h, id);

    expect(find.text(l.convertToProject), findsOneWidget);
    await t.tap(_button);
    await t.pumpAndSettle();

    expect(_text(t, _name), _title);
    expect(
      _text(t, _ideaField),
      '$_title\n\n$_pitch\n\n'
      '${l.projectSeedRationale(_rationale)}\n\n'
      '${l.projectSeedBriefSummary(_summary)}',
    );
    expect(t.takeException(), isNull);
    // Kurucu göndermeden proje açılmaz.
    expect(h.team.createCalls, isEmpty);
    await h.dispose(t);
  });

  testWidgets('kurucu gönderince proje açılır ve proje ekranına gidilir', (
    t,
  ) async {
    final h = AppHarness(_start);
    final id = await _decided(h);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    await t.enterText(_name, 'Kalem');
    await t.pumpAndSettle();
    await t.tap(_submit);
    await t.pumpAndSettle();

    expect(h.team.createCalls, hasLength(1));
    final (pid, name, idea, reason) = h.team.createCalls.single;
    expect((pid, name, reason), ('kalem', 'Kalem', null));
    expect(idea, contains(l.projectSeedRationale(_rationale)));
    expect(routerLocation(t), '/proje/kalem');
    await h.dispose(t);
  });

  testWidgets('bekleyen dosyanın özeti alınmaz', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h, brief: _Brief.pending);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(
      _text(t, _ideaField),
      '$_title\n\n$_pitch\n\n${l.projectSeedRationale(_rationale)}',
    );
    await h.dispose(t);
  });

  testWidgets('dosyasız go fikirde metin özetsiz', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h, brief: _Brief.none);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(_text(t, _ideaField), isNot(contains(_summary)));
    await h.dispose(t);
  });

  testWidgets('uzun başlık ada 80 birime kırpılır', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h, title: 'a' * 120);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(_text(t, _name), '${'a' * 79}$clipMark');
    await h.dispose(t);
  });

  for (final verdict in [Verdict.noGo, Verdict.parked]) {
    testWidgets('${verdict.name} fikirde düğme yok', (t) async {
      final h = AppHarness(_start);
      final id = await _decided(h, verdict: verdict);
      await _open(t, h, id);
      expect(find.text(l.reopen), findsOneWidget);
      expect(_button, findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('havuzdaki ve araştırmadaki fikirde düğme yok', (t) async {
    final h = AppHarness(_start);
    final pool = await h.repo.capture(
      title: 'Havuz fikri',
      importance: Importance.low,
    );
    h.clock.advance(const Duration(hours: 25));
    final research = await h.repo.capture(
      title: 'Araştırma fikri',
      importance: Importance.low,
    );
    await h.repo.startResearch(research.id, overrideReason: 'Test');
    await _open(t, h, pool.id);
    expect(find.text(l.startResearch), findsOneWidget);
    expect(_button, findsNothing);
    final router = ProviderScope.containerOf(
      t.element(find.byType(IdeasScreen, skipOffstage: false)),
    ).read(routerProvider);
    unawaited(router.push('/fikir/${research.id}'));
    await t.pumpAndSettle();
    expect(_button, findsNothing);
    await h.dispose(t);
  });
}
