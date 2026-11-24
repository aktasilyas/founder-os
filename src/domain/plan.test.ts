import assert from 'node:assert/strict';
import { nextAction, canComplete, validatePatch, PlanPatch, type Step, type Dep } from './plan';
import { test as t } from 'vitest';

const step = (id: string, over: Partial<Step> = {}): Step => ({
  id, title: id, phase: 'validate', position: 1, status: 'todo', needsReview: false,
  startedAt: null, requiredCriteria: [], ...over,
});

// a <- b <- d ; a <- c  (b ve c, a'ya bağlı; d, b'ye bağlı)
const deps: Dep[] = [
  { stepId: 'b', dependsOn: 'a' }, { stepId: 'c', dependsOn: 'a' }, { stepId: 'd', dependsOn: 'b' },
];
const plan = (o: Record<string, Partial<Step>> = {}) => [
  step('a', { position: 1, ...o.a }), step('b', { position: 2, phase: 'scope', ...o.b }),
  step('c', { position: 3, phase: 'scope', ...o.c }), step('d', { position: 4, phase: 'build', ...o.d }),
];

t('fresh plan starts with the only ready step', () => {
  const r = nextAction(plan(), deps);
  assert.equal(r.kind, 'start'); assert.equal((r as any).step.id, 'a');
});
t('ready step that unlocks more wins over plan order', () => {
  const done = { status: 'done' as const };
  const r = nextAction(plan({ a: done }), deps); // b (d'yi açar) c'den önce
  assert.equal((r as any).step.id, 'b'); assert.match(r.reason, /1 adımın önünü açıyor/);
});
t('in-progress work comes before starting new work', () => {
  const r = nextAction(plan({ a: { status: 'done' }, c: { status: 'in_progress', startedAt: new Date() } }), deps);
  assert.equal(r.kind, 'continue'); assert.equal((r as any).step.id, 'c');
});
t('needs-review comes before everything except focus', () => {
  const r = nextAction(plan({ a: { status: 'done', needsReview: true }, b: { status: 'in_progress', startedAt: new Date() } }), deps);
  assert.equal(r.kind, 'review'); assert.equal((r as any).step.id, 'a');
});
t('user focus overrides the rules', () => {
  const r = nextAction(plan({ a: { status: 'done', needsReview: true } }), deps, 'd');
  assert.equal((r as any).step.id, 'd'); assert.equal(r.kind, 'start');
});
t('focus on a closed step is ignored', () => {
  const r = nextAction(plan({ a: { status: 'done' } }), deps, 'a');
  assert.equal((r as any).step.id, 'b');
});
t('skipped prerequisite counts as satisfied', () => {
  const r = nextAction(plan({ a: { status: 'skipped' }, b: { status: 'done' }, c: { status: 'done' } }), deps);
  assert.equal((r as any).step.id, 'd');
});
t('only blocked work left -> unblock', () => {
  const r = nextAction(plan({ a: { status: 'blocked' } }), deps);
  assert.equal(r.kind, 'unblock');
});
t('all closed -> none / plan complete', () => {
  const d = { status: 'done' as const };
  const r = nextAction(plan({ a: d, b: d, c: { status: 'skipped' }, d }), deps);
  assert.equal(r.kind, 'none'); assert.equal(r.reason, 'Plan tamamlandı');
});
t('deterministic: same input, same output', () => {
  const s = plan({ a: { status: 'done' } });
  assert.deepEqual(nextAction(s, deps), nextAction([...s].reverse(), deps));
});

t('completion needs evidence for every required criterion', () => {
  const s = step('x', { requiredCriteria: ['c1', 'c2'] });
  assert.deepEqual(canComplete(s, new Set(['c1'])), { ok: false, missing: ['c2'] });
  assert.deepEqual(canComplete(s, new Set(['c1', 'c2'])), { ok: true, override: false });
  assert.deepEqual(canComplete(s, new Set(), 'Kanıt Play Console içinde, link verilemiyor'), { ok: true, override: true });
  assert.equal(canComplete(s, new Set(), '   ').ok, false);
});

const base = plan({ a: { status: 'done' } });
const add = (over: object = {}) => ({
  op: 'add_step' as const, tempId: 'new1', phase: 'build' as const, title: 'Ekip daveti', goal: 'g',
  deliverable: 'd', doneCriteria: ['Davet e-postası gidiyor'], dependsOn: ['b'], why: 'Müşteri ekip koltuğu istedi', ...over,
});
t('valid patch passes', () => {
  const p: PlanPatch = { summary: 's', ops: [add(), { op: 'reopen_step', stepId: 'a', why: 'Kapsam değişti' }, { op: 'skip_step', stepId: 'c', why: 'Gereksiz' }] };
  assert.deepEqual(validatePatch(PlanPatch.parse(p), base, deps), []);
});
t('unknown step id is rejected', () => {
  assert.match(validatePatch({ summary: 's', ops: [add({ dependsOn: ['ghost'] })] }, base, deps).join(), /Bilinmeyen adım: ghost/);
});
t('cycle through new dependency is rejected', () => {
  const p: PlanPatch = { summary: 's', ops: [{ op: 'add_dependency', stepId: 'a', dependsOn: 'd', why: 'w' }] };
  assert.match(validatePatch(p, base, deps).join(), /döngüsü/);
});
t('cycle through an added step is rejected', () => {
  const p: PlanPatch = { summary: 's', ops: [add({ dependsOn: ['d'] }), { op: 'add_dependency', stepId: 'b', dependsOn: 'new1', why: 'w' }] };
  assert.match(validatePatch(p, base, deps).join(), /döngüsü/);
});
t('skipping a closed step and reopening an open one are rejected', () => {
  const p: PlanPatch = { summary: 's', ops: [{ op: 'skip_step', stepId: 'a', why: 'w' }, { op: 'reopen_step', stepId: 'b', why: 'w' }] };
  const e = validatePatch(p, base, deps).join();
  assert.match(e, /Kapanmış adım atlanamaz/); assert.match(e, /Yalnızca kapanmış adım/);
});
t('empty, oversized, criteria-less and reasonless patches are rejected', () => {
  assert.match(validatePatch({ summary: 's', ops: [] }, base, deps).join(), /boş/);
  const many = Array.from({ length: 11 }, (_, i) => add({ tempId: `n${i}` }));
  assert.match(validatePatch({ summary: 's', ops: many }, base, deps).join(), /en fazla 10/);
  assert.match(validatePatch({ summary: 's', ops: [add({ doneCriteria: [] })] }, base, deps).join(), /1-5 kriter/);
  assert.match(validatePatch({ summary: 's', ops: [add({ why: ' ' })] }, base, deps).join(), /gerekçe boş/);
});
t('schema rejects ops the model must not produce (e.g. complete_step)', () => {
  assert.equal(PlanPatch.safeParse({ summary: 's', ops: [{ op: 'complete_step', stepId: 'a', why: 'w' }] }).success, false);
});
