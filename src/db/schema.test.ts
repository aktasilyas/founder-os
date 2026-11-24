import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb } from './client';
import { decisions, events, ideas, suggestions, users } from './schema';

const t0 = new Date('2026-12-01T12:00:00Z');
const idea = (over: Partial<typeof ideas.$inferInsert> = {}) =>
  ({ id: crypto.randomUUID(), ownerId: LOCAL_USER_ID, title: 'Fikir', importance: 2, createdAt: t0, pooledAt: t0, ...over });

test('ilk açılış: iç içe klasörü oluşturur, yerel kullanıcıyı bir kez ekler', () => {
  const file = join(mkdtempSync(join(tmpdir(), 'fos-')), 'a', 'b', 'founder-os.db');
  openDb(file);
  const db = openDb(file);
  expect(db.select().from(users).all().map((u) => u.id)).toEqual([LOCAL_USER_ID]);
});

test.each([
  ['önem 4', { importance: 4 }, /CHECK/],
  ['yalnız boşluk başlık', { title: '   ' }, /CHECK/],
  ['121 karakter başlık', { title: 'a'.repeat(121) }, /CHECK/],
  ['karar tarihi olmadan go', { status: 'go' }, /CHECK/],
  ['başlangıç tarihi olmadan araştırma', { status: 'researching' }, /CHECK/],
  ['bilinmeyen sahip', { ownerId: 'yok' }, /FOREIGN KEY/],
])('ideas reddeder: %s', (_n, over, error) => {
  const db = openDb(':memory:');
  expect(() => db.insert(ideas).values(idea(over as never)).run()).toThrow(error);
});

test('decisions: hedefsiz, boş gerekçeli ve halefsiz "superseded" kayıt reddedilir', () => {
  const db = openDb(':memory:');
  const i = idea(); db.insert(ideas).values(i).run();
  const d = (over: Partial<typeof decisions.$inferInsert> = {}): typeof decisions.$inferInsert => ({ id: crypto.randomUUID(), ownerId: LOCAL_USER_ID, ideaId: i.id, category: 'idea', question: 'q', choice: 'go', rationale: 'r', decidedAt: t0, ...over });
  expect(() => db.insert(decisions).values(d({ ideaId: null })).run()).toThrow(/CHECK/);
  expect(() => db.insert(decisions).values(d({ rationale: '  ' })).run()).toThrow(/CHECK/);
  expect(() => db.insert(decisions).values(d({ status: 'superseded' })).run()).toThrow(/CHECK/);
  db.insert(decisions).values(d()).run();
});

test('events yalnız eklenir', () => {
  const db = openDb(':memory:');
  db.insert(events).values({ ownerId: LOCAL_USER_ID, actor: 'user', type: 'idea.captured', createdAt: t0 }).run();
  // db.run(sql) hatayı DrizzleError ile sarar; sorgu oluşturucu SQLite hatasını olduğu gibi iletir.
  expect(() => db.update(events).set({ type: 'x' }).run()).toThrow(/append-only/);
  expect(() => db.delete(events).run()).toThrow(/append-only/);
});

test('suggestions: hedefsiz ve "pending" iken çözülmüş kayıt reddedilir', () => {
  const db = openDb(':memory:');
  const i = idea(); db.insert(ideas).values(i).run();
  const s = (over: Partial<typeof suggestions.$inferInsert> = {}): typeof suggestions.$inferInsert => ({ id: crypto.randomUUID(), ownerId: LOCAL_USER_ID, ideaId: i.id, kind: 'research_brief', payload: '{}', source: 'agent:x', createdAt: t0, ...over });
  expect(() => db.insert(suggestions).values(s({ ideaId: null })).run()).toThrow(/CHECK/);
  expect(() => db.insert(suggestions).values(s({ resolvedAt: t0 })).run()).toThrow(/CHECK/);
  db.insert(suggestions).values(s()).run();
});
