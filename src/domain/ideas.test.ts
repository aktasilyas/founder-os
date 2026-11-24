import { describe, expect, test } from 'vitest';
import { canActivateProject, canDecideGo, canStartResearch, nextIdeaStatus, type ActiveProjectFact, type IdeaFact } from './ideas';

const H = 3_600_000, D = 24 * H;
const now = new Date('2026-12-01T12:00:00Z');
const ago = (ms: number) => new Date(now.getTime() - ms);
const idea = (id: string, over: Partial<IdeaFact> = {}): IdeaFact => ({ id, status: 'pool', pooledAt: ago(2 * D), ...over });
const project = (over: Partial<ActiveProjectFact> = {}): ActiveProjectFact => ({ id: 'p1', activatedAt: ago(8 * D), lastEvidencedCloseAt: ago(1 * D), ...over });

describe('canStartResearch', () => {
  test('kural ihlali yoksa geçer', () => {
    expect(canStartResearch(idea('a'), [idea('a')], [project()], now)).toEqual({ ok: true, overridden: [] });
  });
  test('K1: başka fikir araştırmada', () => {
    const r = canStartResearch(idea('a'), [idea('a'), idea('b', { status: 'researching' })], [], now);
    expect(r).toEqual({ ok: false, violations: [{ rule: 'K1', researchingIdeaId: 'b' }] });
  });
  test('K4: 23 saat önce havuza girdi, 1 saat kaldı', () => {
    expect(canStartResearch(idea('a', { pooledAt: ago(23 * H) }), [], [], now)).toEqual({ ok: false, violations: [{ rule: 'K4', hoursLeft: 1 }] });
  });
  test('K4: tam 24 saatte geçer', () => {
    expect(canStartResearch(idea('a', { pooledAt: ago(24 * H) }), [], [], now).ok).toBe(true);
  });
  test.each([
    ['8 günlük proje, son kanıt 8 gün önce', { lastEvidencedCloseAt: ago(8 * D) }, [{ rule: 'K5', projectId: 'p1', daysSinceEvidence: 8 }]],
    ['8 günlük proje, hiç kanıt yok', { lastEvidencedCloseAt: null }, [{ rule: 'K5', projectId: 'p1', daysSinceEvidence: null }]],
    ['8 günlük proje, son kanıt 6 gün önce', { lastEvidencedCloseAt: ago(6 * D) }, []],
    ['6 günlük proje, hiç kanıt yok', { activatedAt: ago(6 * D), lastEvidencedCloseAt: null }, []],
  ])('K5: %s', (_n, over, expected) => {
    const r = canStartResearch(idea('a'), [], [project(over)], now);
    expect(r.ok ? [] : r.violations).toEqual(expected);
  });
  test('ihlaller kural sırasıyla birlikte döner', () => {
    const r = canStartResearch(idea('a', { pooledAt: ago(1 * H) }), [idea('b', { status: 'researching' })], [project({ lastEvidencedCloseAt: null })], now);
    expect(r.ok ? [] : r.violations.map((v) => v.rule)).toEqual(['K1', 'K4', 'K5']);
  });
  test('gerekçe ihlali istisnaya çevirir; yalnız boşluk çevirmez', () => {
    const args = [idea('a', { pooledAt: ago(1 * H) }), [], [], now] as const;
    expect(canStartResearch(...args, '   ').ok).toBe(false);
    expect(canStartResearch(...args, 'Rakip dün çıktı, beklenemez')).toEqual({ ok: true, overridden: [{ rule: 'K4', hoursLeft: 23 }] });
  });
});

test('canDecideGo: dosya yoksa K3, gerekçeyle aşılır', () => {
  expect(canDecideGo(true)).toEqual({ ok: true, overridden: [] });
  expect(canDecideGo(false)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  expect(canDecideGo(false, 'Araştırma skill\'i henüz yok')).toEqual({ ok: true, overridden: [{ rule: 'K3' }] });
});

test('canActivateProject: iki aktif projede K2', () => {
  expect(canActivateProject([project()]).ok).toBe(true);
  expect(canActivateProject([project(), project({ id: 'p2' })])).toEqual({ ok: false, violations: [{ rule: 'K2', activeCount: 2 }] });
});

test.each([
  ['pool', 'start_research', 'researching'], ['pool', 'decide_no_go', 'no_go'], ['pool', 'decide_park', 'parked'],
  ['pool', 'decide_go', null], ['pool', 'reopen', null],
  ['researching', 'decide_go', 'go'], ['researching', 'decide_no_go', 'no_go'], ['researching', 'decide_park', 'parked'],
  ['researching', 'start_research', null],
  ['no_go', 'reopen', 'pool'], ['parked', 'reopen', 'pool'],
  ['go', 'reopen', null], ['go', 'start_research', null],
] as const)('geçiş: %s + %s -> %s', (status, action, expected) => {
  expect(nextIdeaStatus(status, action)).toBe(expected);
});
