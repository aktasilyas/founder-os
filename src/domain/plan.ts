// Saf domain fonksiyonları: veritabanı ve AI bilmez, birim testle doğrulanır.
import { z } from 'zod';

export const PHASES = ['validate', 'scope', 'architect', 'build', 'launch', 'measure'] as const;
export type Phase = (typeof PHASES)[number];
export type StepStatus = 'todo' | 'in_progress' | 'blocked' | 'done' | 'skipped';

export interface Step {
  id: string;
  title: string;
  phase: Phase;
  position: number;
  status: StepStatus;
  needsReview: boolean;
  startedAt: Date | null;
  requiredCriteria: string[]; // done_criteria içindeki zorunlu kriterlerin id'leri
}
export interface Dep { stepId: string; dependsOn: string }

const closed = (s: Step) => s.status === 'done' || s.status === 'skipped';
const byPlanOrder = (a: Step, b: Step) =>
  PHASES.indexOf(a.phase) - PHASES.indexOf(b.phase) || a.position - b.position;

/** "Hazır" saklanmaz, türetilir: todo ve tüm ön koşulları kapanmış. */
export function isReady(step: Step, byId: Map<string, Step>, deps: Dep[]): boolean {
  return step.status === 'todo' &&
    deps.filter((d) => d.stepId === step.id).every((d) => closed(byId.get(d.dependsOn)!));
}

export type NextAction =
  | { kind: 'review' | 'continue' | 'start' | 'unblock'; step: Step; reason: string }
  | { kind: 'none'; reason: string };

/** Aynı durum her zaman aynı sonucu verir; AI çağrısı yok. */
export function nextAction(steps: Step[], deps: Dep[], focusStepId?: string | null): NextAction {
  const byId = new Map(steps.map((s) => [s.id, s]));

  // 0. Kullanıcının sabitlediği adım her kuralın önündedir.
  const focus = focusStepId ? byId.get(focusStepId) : undefined;
  if (focus && !closed(focus)) {
    return { kind: focus.status === 'todo' ? 'start' : 'continue', step: focus, reason: 'Bu adımı sen sabitledin' };
  }
  // 1. Üstteki bir karar ya da adım değişti: onaylaması ucuz, görmezden gelmesi pahalı.
  const review = steps.filter((s) => s.needsReview).sort(byPlanOrder)[0];
  if (review) return { kind: 'review', step: review, reason: 'Bağlı bir karar ya da adım değişti' };

  // 2. Başlanmış işi bitir (en eski başlanan önce).
  const wip = steps
    .filter((s) => s.status === 'in_progress')
    .sort((a, b) => (a.startedAt?.getTime() ?? 0) - (b.startedAt?.getTime() ?? 0))[0];
  if (wip) return { kind: 'continue', step: wip, reason: 'Başlanmış ve kapanmamış' };

  // 3. Hazır adımlar: en çok adımın önünü açan, eşitlikte plan sırası.
  const unlocks = (s: Step) => deps.filter((d) => d.dependsOn === s.id).length;
  const ready = steps
    .filter((s) => isReady(s, byId, deps))
    .sort((a, b) => unlocks(b) - unlocks(a) || byPlanOrder(a, b))[0];
  if (ready) {
    const n = unlocks(ready);
    return { kind: 'start', step: ready, reason: n > 0 ? `${n} adımın önünü açıyor` : 'Plan sırasındaki ilk hazır adım' };
  }
  // 4. Hazır iş yok: bloğu çözmek tek ilerleme yolu.
  const blocked = steps.filter((s) => s.status === 'blocked').sort(byPlanOrder)[0];
  if (blocked) return { kind: 'unblock', step: blocked, reason: 'Hazır adım yok; önce bu blok çözülmeli' };

  return { kind: 'none', reason: steps.every(closed) ? 'Plan tamamlandı' : 'Hazır adım yok' };
}

/** Adım yalnızca kanıtla ya da gerekçeli override ile kapanır. */
export function canComplete(step: Step, evidencedCriteria: Set<string>, overrideReason?: string) {
  const missing = step.requiredCriteria.filter((id) => !evidencedCriteria.has(id));
  if (missing.length === 0) return { ok: true as const, override: false };
  if (overrideReason?.trim()) return { ok: true as const, override: true };
  return { ok: false as const, missing };
}

// --- Plan değişikliği: kullanıcı düzenlemesi ve AI önerisi aynı biçimi kullanır ---

const StepRef = z.string().describe('Var olan adımın id değeri ya da bu öneride eklenen adımın tempId değeri');

export const PlanPatch = z.object({
  summary: z.string().describe('Değişikliğin tek cümlelik gerekçesi'),
  ops: z.array(
    z.discriminatedUnion('op', [
      z.object({
        op: z.literal('add_step'),
        tempId: z.string(),
        phase: z.enum(PHASES),
        title: z.string(),
        goal: z.string(),
        deliverable: z.string(),
        doneCriteria: z.array(z.string()).describe('1 ile 5 arası, gözlemlenebilir kriter'),
        dependsOn: z.array(StepRef),
        why: z.string(),
      }),
      z.object({ op: z.literal('skip_step'), stepId: z.string(), why: z.string() }),
      z.object({ op: z.literal('reopen_step'), stepId: z.string(), why: z.string() }),
      z.object({ op: z.literal('add_dependency'), stepId: StepRef, dependsOn: StepRef, why: z.string() }),
    ]),
  ),
});
export type PlanPatch = z.infer<typeof PlanPatch>;

function hasCycle(edges: Array<[string, string]>): boolean {
  const out = new Map<string, string[]>();
  for (const [from, to] of edges) out.set(from, [...(out.get(from) ?? []), to]);
  const state = new Map<string, 'visiting' | 'done'>();
  const visit = (n: string): boolean => {
    if (state.get(n) === 'done') return false;
    if (state.get(n) === 'visiting') return true;
    state.set(n, 'visiting');
    const cyclic = (out.get(n) ?? []).some(visit);
    state.set(n, 'done');
    return cyclic;
  };
  return [...out.keys()].some(visit);
}

/** Şemadan geçen öneri plana uygulanmadan önce buradan geçer. Boş dizi = geçerli. */
export function validatePatch(patch: PlanPatch, steps: Step[], deps: Dep[]): string[] {
  const errors: string[] = [];
  const byId = new Map(steps.map((s) => [s.id, s]));
  const added = new Set(patch.ops.flatMap((o) => (o.op === 'add_step' ? [o.tempId] : [])));
  const known = (id: string) => byId.has(id) || added.has(id);
  const edges: Array<[string, string]> = deps.map((d) => [d.stepId, d.dependsOn]);

  if (patch.ops.length === 0) errors.push('Öneri boş');
  if (patch.ops.length > 10) errors.push('Tek öneride en fazla 10 işlem olabilir');

  for (const o of patch.ops) {
    if (!o.why.trim()) errors.push(`${o.op}: gerekçe boş`);
    switch (o.op) {
      case 'add_step':
        if (byId.has(o.tempId)) errors.push(`tempId var olan bir adımla çakışıyor: ${o.tempId}`);
        if (!o.title.trim() || o.title.length > 160) errors.push('Adım başlığı 1-160 karakter olmalı');
        if (o.doneCriteria.length < 1 || o.doneCriteria.length > 5) errors.push(`"${o.title}": 1-5 kriter gerekli`);
        for (const d of o.dependsOn) {
          if (!known(d)) errors.push(`Bilinmeyen adım: ${d}`);
          edges.push([o.tempId, d]);
        }
        break;
      case 'skip_step': {
        const s = byId.get(o.stepId);
        if (!s) errors.push(`Bilinmeyen adım: ${o.stepId}`);
        else if (closed(s)) errors.push(`Kapanmış adım atlanamaz: ${s.title}`);
        break;
      }
      case 'reopen_step': {
        const s = byId.get(o.stepId);
        if (!s) errors.push(`Bilinmeyen adım: ${o.stepId}`);
        else if (!closed(s)) errors.push(`Yalnızca kapanmış adım yeniden açılır: ${s.title}`);
        break;
      }
      case 'add_dependency':
        if (!known(o.stepId) || !known(o.dependsOn)) errors.push('Bağımlılık bilinmeyen bir adıma işaret ediyor');
        edges.push([o.stepId, o.dependsOn]);
        break;
    }
  }
  if (hasCycle(edges)) errors.push('Bağımlılık döngüsü oluşuyor');
  return errors;
}
