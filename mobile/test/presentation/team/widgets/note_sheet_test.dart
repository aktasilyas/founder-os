import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/team/widgets/note_sheet.dart';

import '../../../support/pump_app.dart';

void main() {
  final field = find.byKey(const ValueKey('note-sheet-field'));
  final submit = find.byKey(const ValueKey('note-sheet-submit'));
  final counter = find.byKey(const ValueKey('note-sheet-counter'));

  /// Sayfayı açar; `results` sayfa kapanınca dönen değeri toplar.
  Future<List<bool>> open(
    WidgetTester t, {
    required NoteSubmit onSubmit,
    String hint = 'Mimar planı yeniden yazacak',
    bool allowEmpty = false,
  }) async {
    final results = <bool>[];
    await pumpApp(
      t,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            results.add(
              await showNoteSheet(
                context,
                title: 'Planı düzelt',
                body: 'Notunu yaz, mimar planı bu notla yeniden yazsın.',
                fieldLabel: 'Not',
                hint: hint,
                hintAgent: 'mimar',
                submitLabel: 'Düzeltmeye gönder',
                onSubmit: onSubmit,
                allowEmpty: allowEmpty,
              ),
            );
          },
          child: const Text('aç'),
        ),
      ),
    );
    await t.tap(find.text('aç'));
    await t.pumpAndSettle();
    return results;
  }

  bool enabled(WidgetTester t) =>
      t
          .widget<FilledButton>(
            find.descendant(of: submit, matching: find.byType(FilledButton)),
          )
          .onPressed !=
      null;

  testWidgets('boş ve yalnız boşluk notta düğme kapalı', (t) async {
    final notes = <String>[];
    await open(
      t,
      onSubmit: (n) async {
        notes.add(n);
        return null;
      },
    );
    expect(find.text('Planı düzelt'), findsOneWidget);
    expect(find.text('Mimar planı yeniden yazacak'), findsOneWidget);
    expect(enabled(t), isFalse);
    await t.enterText(field, '   \n  ');
    await t.pump();
    expect(enabled(t), isFalse);
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(notes, isEmpty);
    await t.enterText(field, 'CSV dışa aktarmayı çıkar.');
    await t.pump();
    expect(enabled(t), isTrue);
  });

  testWidgets('allowEmpty: boş not gönderilebilir, kırpılmış gider', (t) async {
    final notes = <String>[];
    final results = await open(
      t,
      allowEmpty: true,
      onSubmit: (n) async {
        notes.add(n);
        return null;
      },
    );
    expect(enabled(t), isTrue);
    await t.enterText(field, '   ');
    await t.pump();
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(notes, ['']);
    expect(results, [true]);
  });

  testWidgets('sayaç yazılan karakteri gösterir', (t) async {
    await open(t, onSubmit: (_) async => null);
    expect(t.widget<Text>(counter).data, '0/500');
    await t.enterText(field, 'Vade hatırlatması');
    await t.pump();
    expect(t.widget<Text>(counter).data, '17/500');
  });

  testWidgets('500 karakterden fazlası yazılamaz', (t) async {
    await open(t, onSubmit: (_) async => null);
    await t.enterText(field, 'a' * 620);
    await t.pump();
    expect(t.widget<TextField>(field).controller!.text.length, 500);
    expect(t.widget<Text>(counter).data, '500/500');
  });

  testWidgets('not alanı en az dört satır', (t) async {
    await open(t, onSubmit: (_) async => null);
    expect(t.widget<TextField>(field).minLines, 4);
  });

  testWidgets('çift dokunuşta onSubmit bir kez; not kırpılarak gider', (
    t,
  ) async {
    final gate = Completer<String?>();
    final notes = <String>[];
    final results = await open(
      t,
      onSubmit: (n) {
        notes.add(n);
        return gate.future;
      },
    );
    await t.enterText(field, '  Vade hatırlatmasını ikinci sıraya al.  ');
    await t.pump();
    await t.tap(submit);
    await t.tap(submit, warnIfMissed: false);
    await t.pump();
    expect(enabled(t), isFalse);
    await t.tap(submit, warnIfMissed: false);
    await t.pump();
    expect(notes, ['Vade hatırlatmasını ikinci sıraya al.']);
    gate.complete(null);
    await t.pumpAndSettle();
    expect(notes, hasLength(1));
    expect(results, [true]);
  });

  testWidgets('hatada sayfa açık, not yerinde, ileti görünür', (t) async {
    var calls = 0;
    final results = await open(
      t,
      onSubmit: (_) async {
        calls++;
        return calls == 1 ? 'Bu kapıda düzeltme istenemez.' : null;
      },
    );
    await t.enterText(field, 'Kapsamı daralt.');
    await t.pump();
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(find.text('Bu kapıda düzeltme istenemez.'), findsOneWidget);
    expect(field, findsOneWidget);
    expect(t.widget<TextField>(field).controller!.text, 'Kapsamı daralt.');
    expect(results, isEmpty);
    // Hata kendiliğinden yinelenmez; yeniden gönderim yalnız dokunuşla.
    expect(calls, 1);
    expect(enabled(t), isTrue);
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(calls, 2);
    expect(results, [true]);
  });

  testWidgets('başarıda kapanır ve true döner; vazgeçilirse false', (t) async {
    final results = await open(t, onSubmit: (_) async => null);
    await t.enterText(field, 'Tutar alanı virgüllü sayıyı kabul etmiyor.');
    await t.pump();
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(field, findsNothing);
    expect(results, [true]);

    await t.tap(find.text('aç'));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(field, findsNothing);
    expect(results, [true, false]);
  });

  testWidgets('metin ölçeği 2.0 ve 320 dp genişlikte taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await open(
      t,
      onSubmit: (_) async =>
          'Bu proje durduruldu; yeni istek için projeyi yeniden başlat.',
      hint: 'Geliştirici aynı dalda yeniden çalışacak; iş yine sana gelir',
    );
    await t.enterText(field, 'a' * 500);
    await t.pump();
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(submit.hitTestable(), findsOneWidget);
  });

  testWidgets('klavye açıkken gönder düğmesi görünür', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await open(t, onSubmit: (_) async => null);
    t.view.viewInsets = const FakeViewPadding(bottom: 640);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(submit.hitTestable(), findsOneWidget);
    expect(t.getRect(submit).bottom, lessThanOrEqualTo(844 - 320));
    expect(
      t.getSize(submit).height,
      greaterThanOrEqualTo(kMinInteractiveDimension),
    );
  });

  testWidgets('istek sürerken sayfa kapanmaz (dışarı, sürükleme, geri)', (
    t,
  ) async {
    final gate = Completer<String?>();
    final results = await open(t, onSubmit: (_) => gate.future);
    await t.enterText(field, 'not');
    await t.pump();
    await t.tap(submit);
    await t.pump();
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(field, findsOneWidget);
    await t.drag(find.text('Planı düzelt'), const Offset(0, 600));
    await t.pumpAndSettle();
    expect(field, findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(field, findsOneWidget);
    expect(results, isEmpty);
    gate.complete(null);
    await t.pumpAndSettle();
    expect(field, findsNothing);
    expect(results, [true]);
  });

  testWidgets('istek yokken sürükleyerek kapanır', (t) async {
    final results = await open(t, onSubmit: (_) async => null);
    await t.drag(find.text('Planı düzelt'), const Offset(0, 600));
    await t.pumpAndSettle();
    expect(field, findsNothing);
    expect(results, [false]);
  });
}
