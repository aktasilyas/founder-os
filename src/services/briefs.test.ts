import { beforeEach, expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb, type Db } from '@/db/client';
import { events, users } from '@/db/schema';
import { ideaService, NotFoundError, ValidationError } from './ideas';
import { briefService, BriefStateError } from './briefs';

const H = 3_600_000;
let db: Db; let clock: Date; let ideas: ReturnType<typeof ideaService>; let briefs: ReturnType<typeof briefService>; let ideaId: string;
const advance = (ms: number) => { clock = new Date(clock.getTime() + ms); };
const src = { sourceUrl: 'https://example.com/a', accessedAt: '2026-12-01' };
const brief = (over: object = {}) => ({
  ideaId, summary: 'Özet', problem: { who: 'w', pain: 'p', currentAlternatives: [] },
  demandSignals: [], trends: [], competitors: [{ name: 'A', gaps: [], ...src }, { name: 'B', gaps: [], ...src }],
  complaints: [], regulatory: [], platformOptions: [], risks: [], openQuestions: [],
  recommendation: { verdict: 'go', rationale: 'r', confidence: 'medium' }, searchLog: [], ...over,
});
const go = { verdict: 'go' as const, rationale: 'Kendi gerekçem', rejectedAlternative: 'Önce web' };
const lastEvent = () => db.select().from(events).all().at(-1)!;

beforeEach(() => {
  db = openDb(':memory:'); clock = new Date('2026-12-01T12:00:00Z');
  ideas = ideaService(db, LOCAL_USER_ID, () => clock); briefs = briefService(db, LOCAL_USER_ID, () => clock);
  ideaId = ideas.capture({ title: 'Fatura hatırlatıcı', importance: 3 }).id;
  advance(24 * H); ideas.startResearch(ideaId); advance(H);
});

test('gönderim: bekleyen öneri olarak kaydedilir, ajan olayı yazılır', () => {
  const r = briefs.submit(brief(), 'agent:claude-code');
  expect(r.ok).toBe(true);
  expect(briefs.latestForIdea(ideaId)).toMatchObject({ status: 'pending', source: 'agent:claude-code', resolvedAt: null });
  expect(lastEvent()).toMatchObject({ type: 'brief.submitted', actor: 'agent' });
});

test('geçersiz girdi ve araştırmada olmayan fikir reddedilir, kayıt oluşmaz', () => {
  expect(briefs.submit('bozuk', 'agent:x').ok).toBe(false);
  const pool = ideas.capture({ title: 'Havuzdaki', importance: 1 }).id;
  expect(briefs.submit(brief({ ideaId: pool }), 'agent:x')).toEqual({ ok: false, issues: [{ path: 'ideaId', message: 'Bu fikir araştırmada değil' }] });
  expect(briefs.submit(brief({ ideaId: 'yok' }), 'agent:x').ok).toBe(false);
  expect(briefs.latestForIdea(ideaId)).toBeNull();
});

test('ikinci gönderim ilkinin süresini doldurur', () => {
  const first = briefs.submit(brief(), 'agent:x'); advance(H);
  briefs.submit(brief({ summary: 'İkinci' }), 'agent:x');
  expect(briefs.latestForIdea(ideaId)).toMatchObject({ status: 'pending', brief: { summary: 'İkinci' } });
  expect(() => briefs.accept(first.ok ? first.suggestionId : '')).toThrow(BriefStateError);
});

test('kabul K3\'ü karşılar: go kararı istisnasız verilir', () => {
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  expect(briefs.accept(s.suggestionId)).toMatchObject({ status: 'accepted', resolvedAt: clock });
  const r = ideas.decide(ideaId, go);
  expect(r.ok && r.overridden).toEqual([]);
});

test('ret gerekçe ister ve K3\'ü karşılamaz', () => {
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  expect(() => briefs.reject(s.suggestionId, '  ')).toThrow(ValidationError);
  expect(briefs.reject(s.suggestionId, 'Rakipler eksik')).toMatchObject({ status: 'rejected' });
  expect(JSON.parse(lastEvent().payload)).toMatchObject({ reason: 'Rakipler eksik' });
  expect(briefs.rejectReason(s.suggestionId)).toBe('Rakipler eksik');
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
});

test('yeniden açılan fikirde eski kabul edilmiş dosya sayılmaz', () => {
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  briefs.accept(s.suggestionId);
  ideas.decide(ideaId, { verdict: 'parked', rationale: 'Şimdi değil' });
  advance(H); ideas.reopen(ideaId, 'Yeniden bakıyorum'); advance(24 * H); ideas.startResearch(ideaId);
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
});

test('karar bekleyen dosyanın süresini doldurur', () => {
  briefs.submit(brief(), 'agent:x');
  ideas.decide(ideaId, { verdict: 'no_go', rationale: 'Pazar küçük' });
  expect(briefs.latestForIdea(ideaId)).toMatchObject({ status: 'expired' });
});

test('sahiplik: başka kullanıcı ne gönderebilir ne kabul edebilir', () => {
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  db.insert(users).values({ id: 'other', name: 'Other', createdAt: clock }).run();
  const other = briefService(db, 'other', () => clock);
  expect(other.submit(brief(), 'agent:x').ok).toBe(false);
  expect(() => other.accept(s.suggestionId)).toThrow(NotFoundError);
});

test('yeni araştırma turunda önceki turun dosyası güncel sayılmaz', () => {
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  briefs.accept(s.suggestionId);
  ideas.decide(ideaId, { verdict: 'no_go', rationale: 'Şimdi değil' });
  advance(H); ideas.reopen(ideaId, 'Yeniden'); advance(24 * H);
  const r = ideas.startResearch(ideaId); if (!r.ok) throw new Error('beklenmedik');
  expect(briefs.latestForIdea(ideaId)).toMatchObject({ status: 'accepted' });
  expect(briefs.latestForIdea(ideaId, r.idea.researchStartedAt)).toBeNull();
  advance(H); briefs.submit(brief({ summary: 'Yeni tur' }), 'agent:x');
  expect(briefs.latestForIdea(ideaId, r.idea.researchStartedAt)).toMatchObject({ status: 'pending', brief: { summary: 'Yeni tur' } });
});
