import { beforeEach, expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb, type Db } from '@/db/client';
import { events } from '@/db/schema';
import { ideaService } from '@/services/ideas';
import { briefService } from '@/services/briefs';
import { runCli } from './fos';

let db: Db; let clock: Date; let out: string[]; let err: string[]; let files: Record<string, string>; let ideaId: string;
const io = { out: (l: string) => out.push(l), err: (l: string) => err.push(l), readFile: (p: string) => { if (!(p in files)) throw new Error('ENOENT'); return files[p]; } };
const run = (...argv: string[]) => runCli(argv, io, { db, userId: LOCAL_USER_ID, now: () => clock });
const src = { sourceUrl: 'https://example.com/a', accessedAt: '2026-12-01' };
const brief = (over: object = {}) => JSON.stringify({
  ideaId, summary: 'Özet', problem: { who: 'w', pain: 'p', currentAlternatives: [] },
  demandSignals: [], trends: [], competitors: [{ name: 'A', gaps: [], ...src }, { name: 'B', gaps: [], ...src }],
  complaints: [], regulatory: [], platformOptions: [], risks: [], openQuestions: [],
  recommendation: { verdict: 'park', rationale: 'r', confidence: 'low' }, searchLog: [], ...over,
});

beforeEach(() => {
  db = openDb(':memory:'); clock = new Date('2026-12-01T12:00:00Z'); out = []; err = []; files = {};
  const ideas = ideaService(db, LOCAL_USER_ID, () => clock);
  ideaId = ideas.capture({ title: 'Fatura hatırlatıcı', importance: 3 }).id;
  clock = new Date(clock.getTime() + 24 * 3_600_000); ideas.startResearch(ideaId);
});

test('idea list tam kimliği ve başlığı yazar', () => {
  expect(run('idea', 'list')).toBe(0);
  expect(out.join('\n')).toContain(`${ideaId}  researching  3  Fatura hatırlatıcı`);
});

test('idea show --md bağlamı yazar; bilinmeyen kimlikte 1 döner', () => {
  expect(run('idea', 'show', ideaId, '--md')).toBe(0);
  expect(out.join('\n')).toContain('# Fatura hatırlatıcı');
  expect(out.join('\n')).toContain('Durum: researching');
  expect(run('idea', 'show', 'yok', '--md')).toBe(1);
  expect(err.at(-1)).toBe('Fikir bulunamadı');
});

test('research submit: geçerli dosya kaydedilir', () => {
  files['b.json'] = brief();
  expect(run('research', 'submit', 'b.json', '--source', 'agent:claude-code')).toBe(0);
  expect(out.at(-1)).toMatch(/^Kaydedildi: .+\. İlyas'ın onayını bekliyor\.$/);
  expect(briefService(db, LOCAL_USER_ID).latestForIdea(ideaId)).toMatchObject({ status: 'pending', source: 'agent:claude-code' });
});

test('research submit: hatalar okunur biçimde döner, kayıt oluşmaz', () => {
  files['tek-rakip.json'] = brief({ competitors: [{ name: 'A', gaps: [], ...src }] });
  files['bozuk.json'] = '{ bu json değil';
  files['buyuk.json'] = ' '.repeat(1_048_577);
  expect(run('research', 'submit', 'tek-rakip.json')).toBe(1);
  expect(err.at(-1)).toBe('competitors: En az 2 rakip ya da en az 3 arama sorgusu gerekli');
  expect(run('research', 'submit', 'bozuk.json')).toBe(1);
  expect(err.at(-1)).toBe('Geçersiz JSON');
  expect(run('research', 'submit', 'buyuk.json')).toBe(1);
  expect(err.at(-1)).toBe('Dosya çok büyük (en fazla 1 MB)');
  expect(run('research', 'submit', 'yok.json')).toBe(1);
  expect(err.at(-1)).toBe('Dosya okunamadı: yok.json');
  expect(briefService(db, LOCAL_USER_ID).latestForIdea(ideaId)).toBeNull();
});

test.each([
  [['idea', 'decide', 'x', 'go']], [['idea', 'start-research', 'x']], [['step', 'close', 'x']],
  [['research', 'accept', 'x']], [['override', 'K3']], [[]],
])('K7: %j komutu yoktur', (argv) => {
  expect(run(...argv)).toBe(2);
  expect(err[0]).toBe('Bilinmeyen komut');
});

test('research submit: BOM ile yazılmış dosya kabul edilir', () => {
  files['bom.json'] = '﻿' + brief();
  expect(run('research', 'submit', 'bom.json', '--source', 'agent:codex')).toBe(0);
});

test('research submit: komut satırından gelen her dosya ajan çıktısıdır', () => {
  files['b.json'] = brief();
  expect(run('research', 'submit', 'b.json', '--source', 'ben')).toBe(0);
  const latest = briefService(db, LOCAL_USER_ID).latestForIdea(ideaId);
  expect(latest).toMatchObject({ source: 'agent:ben' });
  const ev = db.select().from(events).all().at(-1)!;
  expect(ev).toMatchObject({ type: 'brief.submitted', actor: 'agent' });
});

test('idea show: önceki araştırma turunun dosyası yazılmaz', () => {
  files['b.json'] = brief();
  run('research', 'submit', 'b.json', '--source', 'agent:x');
  const s = briefService(db, LOCAL_USER_ID, () => clock);
  s.reject(s.latestForIdea(ideaId)!.id, 'Eski tur');
  const ideas = ideaService(db, LOCAL_USER_ID, () => clock);
  ideas.decide(ideaId, { verdict: 'parked', rationale: 'r' });
  clock = new Date(clock.getTime() + 3_600_000); ideas.reopen(ideaId, 'yeniden');
  clock = new Date(clock.getTime() + 24 * 3_600_000); ideas.startResearch(ideaId);
  out = [];
  expect(run('idea', 'show', ideaId, '--md')).toBe(0);
  expect(out.join('\n')).not.toContain('Eski tur');
});
