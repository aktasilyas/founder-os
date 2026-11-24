import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/db/app_database.dart';

import '../../support/fixed_clock.dart';
import '../../support/test_database.dart';

final t0 = DateTime.utc(2026, 12, 1, 12);

Matcher throwsContaining(String part) =>
    throwsA(predicate<Object>((e) => '$e'.contains(part)));

IdeasCompanion idea({
  String id = 'i1',
  String ownerId = AppDatabase.localUserId,
  String title = 'Fikir',
  int importance = 2,
  String? status,
  DateTime? pooledAt,
}) => IdeasCompanion.insert(
  id: id,
  ownerId: ownerId,
  title: title,
  importance: importance,
  createdAt: t0,
  pooledAt: pooledAt ?? t0,
  status: status == null ? const Value.absent() : Value(status),
);

void main() {
  // Dosya testleri aynı dosyayı art arda açar; uyarı gürültüdür.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  setUp(() => db = memoryDatabase(FixedClock(t0)));
  tearDown(() => db.close());

  test('ilk açılış: yerel kullanıcıyı bir kez ekler', () async {
    final dir = Directory.systemTemp.createTempSync('fos-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/founder-os.db');
    for (var i = 0; i < 2; i++) {
      final d = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
      await d.select(d.users).get();
      await d.close();
    }
    final d = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
    addTearDown(d.close);
    final rows = await d.select(d.users).get();
    expect(rows.map((u) => (u.id, u.name)), [('local', '')]);
  });

  test('yeniden açılış: fikir ve olay kaydı korunur', () async {
    final dir = Directory.systemTemp.createTempSync('fos-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/founder-os.db');
    final first = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
    await first.into(first.ideas).insert(idea());
    await first
        .into(first.events)
        .insert(
          EventsCompanion.insert(
            ownerId: AppDatabase.localUserId,
            actor: 'user',
            type: 'idea.captured',
            createdAt: t0,
          ),
        );
    await first.close();
    final second = AppDatabase(NativeDatabase(file), clock: FixedClock(t0));
    addTearDown(second.close);
    expect((await second.select(second.ideas).get()).single.id, 'i1');
    expect(
      (await second.select(second.events).get()).single.type,
      'idea.captured',
    );
  });

  final rejected = <(String, IdeasCompanion, String)>[
    ('önem 4', idea(importance: 4), 'CHECK'),
    ('yalnız boşluk başlık', idea(title: '   '), 'CHECK'),
    ('121 karakter başlık', idea(title: 'a' * 121), 'CHECK'),
    ('karar tarihi olmadan go', idea(status: 'go'), 'CHECK'),
    (
      'başlangıç tarihi olmadan araştırma',
      idea(status: 'researching'),
      'CHECK',
    ),
    ('bilinmeyen sahip', idea(ownerId: 'yok'), 'FOREIGN KEY'),
  ];
  for (final (name, row, expected) in rejected) {
    test('ideas reddeder: $name', () async {
      await expectLater(
        db.into(db.ideas).insert(row),
        throwsContaining(expected),
      );
    });
  }

  test('decisions: hedefsiz, boş gerekçeli ve halefsiz "superseded" kayıt reddedilir', () async {
    await db.into(db.ideas).insert(idea());
    var n = 0;
    DecisionsCompanion d({
      String? ideaId = 'i1',
      String rationale = 'r',
      String? status,
    }) => DecisionsCompanion.insert(
      id: 'd-${n++}',
      ownerId: AppDatabase.localUserId,
      ideaId: Value(ideaId),
      category: 'idea',
      question: 'q',
      choice: 'go',
      rationale: rationale,
      decidedAt: t0,
      status: status == null ? const Value.absent() : Value(status),
    );
    await expectLater(
      db.into(db.decisions).insert(d(ideaId: null)),
      throwsContaining('CHECK'),
    );
    await expectLater(
      db.into(db.decisions).insert(d(rationale: '  ')),
      throwsContaining('CHECK'),
    );
    await expectLater(
      db.into(db.decisions).insert(d(status: 'superseded')),
      throwsContaining('CHECK'),
    );
    await db.into(db.decisions).insert(d());
    expect(await db.select(db.decisions).get(), hasLength(1));
  });

  group('suggestions', () {
    var n = 0;
    SuggestionsCompanion s({
      String? ideaId = 'i1',
      String? projectId,
      DateTime? resolvedAt,
      String kind = 'research_brief',
      String? status,
      String source = 'agent:x',
    }) => SuggestionsCompanion.insert(
      id: 's-${n++}',
      ownerId: AppDatabase.localUserId,
      ideaId: Value(ideaId),
      projectId: Value(projectId),
      kind: kind,
      payload: '{}',
      source: source,
      createdAt: t0,
      resolvedAt: Value(resolvedAt),
      status: status == null ? const Value.absent() : Value(status),
    );

    setUp(() => db.into(db.ideas).insert(idea()));

    final rejectedSuggestions = <(String, SuggestionsCompanion Function())>[
      ('bilinmeyen tür', () => s(kind: 'note')),
      ('bilinmeyen durum', () => s(status: 'done', resolvedAt: t0)),
      ('yalnız boşluk kaynak', () => s(source: '   ')),
    ];
    for (final (name, row) in rejectedSuggestions) {
      test('suggestions reddeder: $name', () async {
        await expectLater(
          db.into(db.suggestions).insert(row()),
          throwsContaining('CHECK'),
        );
        expect(await db.select(db.suggestions).get(), isEmpty);
      });
    }

    test(
      'suggestions: hedefsiz ve "pending" iken çözülmüş kayıt reddedilir',
      () async {
        await expectLater(
          db.into(db.suggestions).insert(s(ideaId: null)),
          throwsContaining('CHECK'),
        );
        await expectLater(
          db.into(db.suggestions).insert(s(resolvedAt: t0)),
          throwsContaining('CHECK'),
        );
        await db.into(db.suggestions).insert(s());
        final row = await db.select(db.suggestions).getSingle();
        expect(row.status, 'pending');
        expect(row.resolvedAt, null);
        expect(row.createdAt, t0);
      },
    );

    test('suggestions: hem fikir hem proje hedefli kayıt reddedilir', () async {
      await expectLater(
        db.into(db.suggestions).insert(s(projectId: 'p1')),
        throwsContaining('CHECK'),
      );
      expect(await db.select(db.suggestions).get(), isEmpty);
    });
  });

  test('events yalnız eklenir', () async {
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            ownerId: AppDatabase.localUserId,
            actor: 'user',
            type: 'idea.captured',
            createdAt: t0,
          ),
        );
    await expectLater(
      db.customStatement("UPDATE events SET type = 'x'"),
      throwsContaining('append-only'),
    );
    await expectLater(
      db.customStatement('DELETE FROM events'),
      throwsContaining('append-only'),
    );
  });

  test('zaman UTC milisaniye olarak saklanır', () async {
    final t = DateTime.utc(2026, 12, 1, 12, 0, 0, 123);
    await db.into(db.ideas).insert(idea(pooledAt: t));
    final raw = await db
        .customSelect('SELECT pooled_at FROM ideas')
        .getSingle();
    expect(raw.read<int>('pooled_at'), t.millisecondsSinceEpoch);
    final row = await db.select(db.ideas).getSingle();
    expect(row.pooledAt, t);
    expect(row.pooledAt.isUtc, isTrue);
  });
}
