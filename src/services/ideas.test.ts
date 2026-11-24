import { eq } from 'drizzle-orm';
import { beforeEach, expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb, type Db } from '@/db/client';
import { decisions, events, ideas, users } from '@/db/schema';
import { ideaService, InvalidTransitionError, NotFoundError, ValidationError } from './ideas';

const H = 3_600_000;
let db: Db; let clock: Date; let svc: ReturnType<typeof ideaService>;
const advance = (ms: number) => { clock = new Date(clock.getTime() + ms); };
const types = () => db.select().from(events).all().map((e) => e.type);

beforeEach(() => {
  db = openDb(':memory:'); clock = new Date('2026-12-01T12:00:00Z');
  svc = ideaService(db, LOCAL_USER_ID, () => clock);
});

test('capture: başlığı kırpar, olay yazar; geçersiz başlıkta satır oluşmaz', () => {
  expect(svc.capture({ title: '  Fatura hatırlatıcı  ', importance: 3 }).title).toBe('Fatura hatırlatıcı');
  expect(types()).toEqual(['idea.captured']);
  expect(() => svc.capture({ title: '   ', importance: 2 })).toThrow(ValidationError);
  expect(() => svc.capture({ title: 'a'.repeat(121), importance: 2 })).toThrow(ValidationError);
  expect(db.select().from(ideas).all()).toHaveLength(1);
});

test('list: havuz önem azalan, sonra eski olan önce', () => {
  svc.capture({ title: 'düşük', importance: 1 }); advance(H);
  svc.capture({ title: 'yüksek-eski', importance: 3 }); advance(H);
  svc.capture({ title: 'yüksek-yeni', importance: 3 });
  expect(svc.list().pool.map((i) => i.title)).toEqual(['yüksek-eski', 'yüksek-yeni', 'düşük']);
});

test('K4: 24 saat dolmadan araştırma başlamaz, dolunca başlar', () => {
  const a = svc.capture({ title: 'a', importance: 2 });
  expect(svc.startResearch(a.id)).toEqual({ ok: false, violations: [{ rule: 'K4', hoursLeft: 24 }] });
  advance(24 * H);
  const r = svc.startResearch(a.id);
  expect(r.ok && r.idea.status).toBe('researching');
  expect(types()).toEqual(['idea.captured', 'research.started']);
});

test('K1: art arda iki başlatmada ikincisi takılır; gerekçeyle aşılır ve kayda geçer', () => {
  const a = svc.capture({ title: 'a', importance: 2 }); const b = svc.capture({ title: 'b', importance: 2 });
  advance(24 * H); svc.startResearch(a.id);
  expect(svc.startResearch(b.id)).toEqual({ ok: false, violations: [{ rule: 'K1', researchingIdeaId: a.id }] });
  expect(svc.startResearch(b.id, '   ').ok).toBe(false);
  const r = svc.startResearch(b.id, 'İkisi aynı pazarda, birlikte bakılmalı');
  expect(r.ok && r.overridden).toEqual([{ rule: 'K1', researchingIdeaId: a.id }]);
  const ov = db.select().from(events).where(eq(events.type, 'limit.overridden')).all();
  expect(ov.map((e) => JSON.parse(e.payload))).toEqual([{ rule: 'K1', reason: 'İkisi aynı pazarda, birlikte bakılmalı' }]);
});

test('bayat sekme: zaten araştırmadaki fikir yeniden başlatılamaz', () => {
  const a = svc.capture({ title: 'a', importance: 2 }); advance(24 * H); svc.startResearch(a.id);
  expect(() => svc.startResearch(a.id)).toThrow(InvalidTransitionError);
});

test('bayat sekme: görülen durum değişmişse geçerli geçiş de reddedilir', () => {
  const a = svc.capture({ title: 'a', importance: 2 }); advance(24 * H);
  svc.startResearch(a.id, undefined, 'pool'); // B sekmesi araştırmaya aldı
  // A sekmesi fikri hâlâ havuzda görüyor ve No-go veriyor: researching + no_go geçerli ama bayat.
  expect(() => svc.decide(a.id, { verdict: 'no_go', rationale: 'r', expectedStatus: 'pool' })).toThrow(InvalidTransitionError);
  svc.decide(a.id, { verdict: 'parked', rationale: 'r', expectedStatus: 'researching' });
  expect(() => svc.reopen(a.id, 'neden', 'researching')).toThrow(InvalidTransitionError);
  svc.reopen(a.id, 'neden', 'parked');
  expect(() => svc.startResearch(a.id, 'acele', 'parked')).toThrow(InvalidTransitionError);
  expect(db.select().from(decisions).all()).toHaveLength(1);
});

test('decide go: dosya yoksa K3; gerekçeyle geçer; karar ve olay yazılır', () => {
  const a = svc.capture({ title: 'a', importance: 2 }); advance(24 * H); svc.startResearch(a.id);
  const input = { verdict: 'go' as const, rationale: 'Üç rakip de mobil değil', rejectedAlternative: 'Önce web sürümü' };
  expect(() => svc.decide(a.id, { ...input, rationale: ' ' })).toThrow(ValidationError);
  expect(() => svc.decide(a.id, { ...input, rejectedAlternative: undefined })).toThrow(ValidationError);
  expect(svc.decide(a.id, input)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  const r = svc.decide(a.id, { ...input, overrideReason: 'Araştırma skill\'i Dilim 2\'de geliyor' });
  expect(r.ok && r.idea.status).toBe('go');
  const d = db.select().from(decisions).all();
  expect(d).toHaveLength(1);
  expect(d[0]).toMatchObject({ category: 'idea', choice: 'go', status: 'accepted', alternatives: JSON.stringify([{ name: 'Önce web sürümü' }]) });
  expect(types().slice(-2)).toEqual(['idea.decided', 'limit.overridden']);
});

test('park, yeniden aç: bekleme süresi yeniden başlar; yeni karar eskisinin yerini alır', () => {
  const a = svc.capture({ title: 'a', importance: 2 });
  const revisitAt = new Date('2027-01-12T00:00:00Z');
  svc.decide(a.id, { verdict: 'parked', rationale: 'Önce eldeki proje', revisitAt });
  expect(svc.list().decided[0]).toMatchObject({ status: 'parked', revisitAt });
  expect(() => svc.reopen(a.id, ' ')).toThrow(ValidationError);
  advance(48 * H);
  expect(svc.reopen(a.id, 'Eldeki proje bitti')).toMatchObject({ status: 'pool', pooledAt: clock, decidedAt: null, revisitAt: null });
  expect(svc.startResearch(a.id)).toEqual({ ok: false, violations: [{ rule: 'K4', hoursLeft: 24 }] });
  svc.decide(a.id, { verdict: 'no_go', rationale: 'Pazar küçük' });
  const [oldD, newD] = db.select().from(decisions).orderBy(decisions.decidedAt).all();
  expect(oldD).toMatchObject({ status: 'superseded', supersededBy: newD.id });
});

test('sahiplik: başka kullanıcı yerel kullanıcının fikrini göremez ve değiştiremez', () => {
  const a = svc.capture({ title: 'a', importance: 2 });
  db.insert(users).values({ id: 'other', name: 'Other', createdAt: clock }).run();
  const other = ideaService(db, 'other', () => clock);
  expect(other.list()).toEqual({ researching: [], pool: [], decided: [] });
  expect(() => other.startResearch(a.id)).toThrow(NotFoundError);
});
