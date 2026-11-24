'use server';

import { revalidatePath } from 'next/cache';
import { getDb, LOCAL_USER_ID } from '@/db/client';
import type { IdeaStatus, Verdict, Violation } from '@/domain/ideas';
import { briefService, BriefStateError } from '@/services/briefs';
import { ideaService, InvalidTransitionError, NotFoundError, ValidationError, type GateResult } from '@/services/ideas';

export type ActionState =
  | { ok: true }
  | { ok: false; violations?: Violation[]; fieldError?: 'title' | 'rationale' | 'rejectedAlternative' | 'reason'; stale?: true };

const service = () => ideaService(getDb(), LOCAL_USER_ID);

const str = (form: FormData, key: string): string => {
  const v = form.get(key);
  return typeof v === 'string' ? v : '';
};
const optional = (form: FormData, key: string): string | undefined => str(form, key) || undefined;

const importance = (form: FormData): 1 | 2 | 3 => {
  const n = Number(str(form, 'importance'));
  return n === 1 || n === 3 ? n : 2;
};

const VERDICTS: readonly Verdict[] = ['go', 'no_go', 'parked'];
const STATUSES: readonly IdeaStatus[] = ['pool', 'researching', 'go', 'no_go', 'parked'];

/** Formun gösterildiği andaki durum; bayat sekme tespiti için servise gider. */
const expected = (form: FormData): IdeaStatus | undefined => {
  const v = str(form, 'expectedStatus') as IdeaStatus;
  return STATUSES.includes(v) ? v : undefined;
};

/** Servis sonucunu ve hatalarını arayüz durumuna çevirir. */
function run(fn: () => GateResult | unknown): ActionState {
  try {
    const result = fn();
    if (result && typeof result === 'object' && 'ok' in result && result.ok === false) {
      return { ok: false, violations: (result as Extract<GateResult, { ok: false }>).violations };
    }
  } catch (e) {
    if (e instanceof ValidationError) return { ok: false, fieldError: e.field };
    if (e instanceof InvalidTransitionError || e instanceof NotFoundError || e instanceof BriefStateError) return { ok: false, stale: true };
    throw e;
  }
  // layout: liste ve /fikirler/[id] inceleme sayfası birlikte yenilenir.
  revalidatePath('/fikirler', 'layout');
  return { ok: true };
}

export async function captureIdeaAction(_prev: ActionState | null, form: FormData): Promise<ActionState> {
  return run(() => service().capture({ title: str(form, 'title'), pitch: optional(form, 'pitch'), importance: importance(form) }));
}

export async function startResearchAction(_prev: ActionState | null, form: FormData): Promise<ActionState> {
  return run(() => service().startResearch(str(form, 'ideaId'), optional(form, 'overrideReason'), expected(form)));
}

export async function decideIdeaAction(_prev: ActionState | null, form: FormData): Promise<ActionState> {
  const verdict = str(form, 'verdict') as Verdict;
  if (!VERDICTS.includes(verdict)) return { ok: false, stale: true };
  const revisit = str(form, 'revisitAt');
  return run(() =>
    service().decide(str(form, 'ideaId'), {
      verdict,
      rationale: str(form, 'rationale'),
      rejectedAlternative: optional(form, 'rejectedAlternative'),
      revisitAt: revisit ? new Date(`${revisit}T00:00:00Z`) : undefined,
      overrideReason: optional(form, 'overrideReason'),
      expectedStatus: expected(form),
    }),
  );
}

export async function reopenIdeaAction(_prev: ActionState | null, form: FormData): Promise<ActionState> {
  return run(() => service().reopen(str(form, 'ideaId'), str(form, 'reason'), expected(form)));
}

export async function acceptBriefAction(_prev: ActionState | null, form: FormData): Promise<ActionState> {
  return run(() => briefService(getDb(), LOCAL_USER_ID).accept(str(form, 'suggestionId')));
}

export async function rejectBriefAction(_prev: ActionState | null, form: FormData): Promise<ActionState> {
  return run(() => briefService(getDb(), LOCAL_USER_ID).reject(str(form, 'suggestionId'), str(form, 'reason')));
}
