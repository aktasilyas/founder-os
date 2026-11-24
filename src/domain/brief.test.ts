import { readFileSync } from 'node:fs';
import { expect, test } from 'vitest';
import { parseBrief, validateBrief } from './brief';

const src = { sourceUrl: 'https://example.com/a', accessedAt: '2026-12-01' };
const valid = (over: object = {}) => ({
  ideaId: 'i1', summary: 'Ajanslar geciken faturayı elle takip ediyor.',
  problem: { who: 'Küçük ajans kurucuları', pain: 'Geciken fatura', currentAlternatives: ['Excel'] },
  demandSignals: [{ claim: 'c', strength: 'weak', ...src }], trends: [],
  competitors: [{ name: 'A', gaps: ['g'], ...src }, { name: 'B', pricing: '9 $', gaps: [], ...src }],
  complaints: [], regulatory: [], platformOptions: [], risks: [], openQuestions: [],
  recommendation: { verdict: 'park', rationale: 'Talep işareti zayıf', confidence: 'low' },
  searchLog: ['invoice reminder alternatives'], ...over,
});
const paths = (input: unknown) => { const r = parseBrief(input); return r.ok ? [] : r.issues.map((i) => i.path); };

test('geçerli dosya ayrıştırılır', () => {
  expect(parseBrief(valid()).ok).toBe(true);
});

test.each([
  ['boş özet', { summary: '  ' }, 'summary'],
  ['javascript: linki', { competitors: [{ name: 'A', gaps: [], sourceUrl: 'javascript:alert(1)', accessedAt: '2026-12-01' }] }, 'competitors.0.sourceUrl'],
  ['data: linki', { demandSignals: [{ claim: 'c', strength: 'weak', sourceUrl: 'data:text/html,x', accessedAt: '2026-12-01' }] }, 'demandSignals.0.sourceUrl'],
  ['yanlış tarih biçimi', { demandSignals: [{ claim: 'c', strength: 'weak', sourceUrl: 'https://e.com', accessedAt: '01.12.2026' }] }, 'demandSignals.0.accessedAt'],
  ['bilinmeyen karar', { recommendation: { verdict: 'evet', rationale: 'r', confidence: 'low' } }, 'recommendation.verdict'],
  ['boş öneri gerekçesi', { recommendation: { verdict: 'go', rationale: ' ', confidence: 'low' } }, 'recommendation.rationale'],
])('şema reddeder: %s', (_n, over, path) => {
  expect(paths(valid(over))).toContain(path);
});

test('nesne olmayan girdi reddedilir', () => {
  expect(parseBrief('merhaba').ok).toBe(false);
  expect(parseBrief(null).ok).toBe(false);
});

test('validateBrief: fikir araştırmada olmalı', () => {
  const r = parseBrief(valid()); if (!r.ok) throw new Error('beklenmedik');
  expect(validateBrief(r.brief, ['i1'])).toEqual([]);
  expect(validateBrief(r.brief, ['baska'])).toEqual([{ path: 'ideaId', message: 'Bu fikir araştırmada değil' }]);
});

test('validateBrief: en az 2 rakip ya da en az 3 sorgu', () => {
  const one = [{ name: 'A', gaps: [], ...src }];
  const few = parseBrief(valid({ competitors: one, searchLog: ['q1', 'q2'] })); if (!few.ok) throw new Error('beklenmedik');
  expect(validateBrief(few.brief, ['i1'])).toEqual([{ path: 'competitors', message: 'En az 2 rakip ya da en az 3 arama sorgusu gerekli' }]);
  const enough = parseBrief(valid({ competitors: one, searchLog: ['q1', 'q2', 'q3'] })); if (!enough.ok) throw new Error('beklenmedik');
  expect(validateBrief(enough.brief, ['i1'])).toEqual([]);
});

test('skill iskeleti şemayla uyumlu', () => {
  const md = readFileSync('.claude/skills/idea-research/SKILL.md', 'utf8');
  const json = md.split('## 6. Dosya iskeleti')[1].match(/```json\r?\n([\s\S]*?)```/)![1];
  const skeleton = JSON.parse(json);
  const filled = { ...skeleton, summary: 'x', recommendation: { ...skeleton.recommendation, rationale: 'x' } };
  expect(parseBrief(filled).ok).toBe(true);
});

test.each([
  ['yalnız şema', 'https://'],
  ['noktasız alan adı', 'https://ornek'],
  ['boşluklu adres', 'https://ornek .com/a'],
  ['şemasız', 'ornek.com/a'],
])('kaynak linki tam adres olmalı: %s', (_n, url) => {
  const one = [{ name: 'A', gaps: [], sourceUrl: url, accessedAt: '2026-12-01' }];
  expect(paths(valid({ competitors: one }))).toContain('competitors.0.sourceUrl');
});

test('tam adres kabul edilir', () => {
  const ok = [
    { name: 'A', gaps: [], sourceUrl: 'http://sub.ornek.com.tr/yol?x=1#b', accessedAt: '2026-12-01' },
    { name: 'B', gaps: [], sourceUrl: 'https://news.ycombinator.com/item?id=1', accessedAt: '2026-12-01' },
  ];
  expect(parseBrief(valid({ competitors: ok })).ok).toBe(true);
});
