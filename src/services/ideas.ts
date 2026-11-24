// Fikir servisi: kuralları domain'den alır, durumu ve olay kaydını tek transaction'da yazar.
import { randomUUID } from 'node:crypto';
import { and, asc, desc, eq, gte, inArray } from 'drizzle-orm';
import type { Db } from '@/db/client';
import { decisions, events, ideas, suggestions } from '@/db/schema';
import {
  canDecideGo,
  canStartResearch,
  nextIdeaStatus,
  type ActiveProjectFact,
  type IdeaAction,
  type IdeaFact,
  type IdeaStatus,
  type Verdict,
  type Violation,
} from '@/domain/ideas';

export class NotFoundError extends Error {
  constructor(readonly ideaId: string) {
    super(`idea not found: ${ideaId}`);
    this.name = 'NotFoundError';
  }
}

export class InvalidTransitionError extends Error {
  constructor(readonly ideaId: string, readonly status: IdeaStatus, readonly action: IdeaAction) {
    super(`invalid transition: ${status} + ${action} (${ideaId})`);
    this.name = 'InvalidTransitionError';
  }
}

export class ValidationError extends Error {
  constructor(readonly field: 'title' | 'rationale' | 'rejectedAlternative' | 'reason') {
    super(`invalid field: ${field}`);
    this.name = 'ValidationError';
  }
}

export type IdeaRow = typeof ideas.$inferSelect;
export type GateResult = { ok: true; idea: IdeaRow; overridden: Violation[] } | { ok: false; violations: Violation[] };

type Tx = Parameters<Parameters<Db['transaction']>[0]>[0];

const TITLE_MAX = 120;
const VERDICT_ACTION: Record<Verdict, IdeaAction> = { go: 'decide_go', no_go: 'decide_no_go', parked: 'decide_park' };
const DECIDED: IdeaStatus[] = ['go', 'no_go', 'parked'];

const fact = (i: IdeaRow): IdeaFact => ({ id: i.id, status: i.status, pooledAt: i.pooledAt });

export function ideaService(db: Db, userId: string, now: () => Date = () => new Date()) {
  const find = (ideaId: string): IdeaRow => {
    const row = db.select().from(ideas).where(and(eq(ideas.id, ideaId), eq(ideas.ownerId, userId))).get();
    if (!row) throw new NotFoundError(ideaId);
    return row;
  };

  /** expectedStatus: arayüzün gördüğü durum. Farklıysa geçiş geçerli olsa bile bayat sayılır. */
  const transitionOrThrow = (idea: IdeaRow, action: IdeaAction, expectedStatus?: IdeaStatus): IdeaStatus => {
    if (expectedStatus !== undefined && idea.status !== expectedStatus) throw new InvalidTransitionError(idea.id, idea.status, action);
    const next = nextIdeaStatus(idea.status, action);
    if (next === null) throw new InvalidTransitionError(idea.id, idea.status, action);
    return next;
  };

  const logEvent = (tx: Tx, ideaId: string, type: string, payload: object, at: Date) =>
    tx.insert(events).values({ ownerId: userId, ideaId, actor: 'user', type, payload: JSON.stringify(payload), createdAt: at }).run();

  const logOverrides = (tx: Tx, ideaId: string, overridden: Violation[], reason: string | undefined, at: Date) => {
    for (const v of overridden) logEvent(tx, ideaId, 'limit.overridden', { rule: v.rule, reason: reason?.trim() }, at);
  };

  // Projeler Dilim 3'te gelir; o zamana kadar aktif proje yoktur.
  const activeProjectFacts = (): ActiveProjectFact[] => [];
  /** K3: bu araştırma turunda (research_started_at sonrası) kabul edilmiş bir araştırma dosyası var mı. */
  const hasAcceptedBrief = (idea: IdeaRow): boolean => {
    if (!idea.researchStartedAt) return false;
    const row = db
      .select({ id: suggestions.id })
      .from(suggestions)
      .where(
        and(
          eq(suggestions.ownerId, userId),
          eq(suggestions.ideaId, idea.id),
          eq(suggestions.kind, 'research_brief'),
          eq(suggestions.status, 'accepted'),
          gte(suggestions.createdAt, idea.researchStartedAt),
        ),
      )
      .get();
    return row !== undefined;
  };

  return {
    capture(input: { title: string; pitch?: string; importance: 1 | 2 | 3 }): IdeaRow {
      const title = input.title.trim();
      if (title.length < 1 || title.length > TITLE_MAX) throw new ValidationError('title');
      const at = now();
      return db.transaction((tx) => {
        const row = tx
          .insert(ideas)
          .values({ id: randomUUID(), ownerId: userId, title, pitch: input.pitch?.trim() ?? '', importance: input.importance, createdAt: at, pooledAt: at })
          .returning()
          .get();
        logEvent(tx, row.id, 'idea.captured', { title, importance: input.importance }, at);
        return row;
      });
    },

    list(): { researching: IdeaRow[]; pool: IdeaRow[]; decided: IdeaRow[] } {
      const mine = eq(ideas.ownerId, userId);
      return {
        researching: db.select().from(ideas).where(and(mine, eq(ideas.status, 'researching'))).orderBy(asc(ideas.researchStartedAt)).all(),
        pool: db.select().from(ideas).where(and(mine, eq(ideas.status, 'pool'))).orderBy(desc(ideas.importance), asc(ideas.pooledAt)).all(),
        decided: db.select().from(ideas).where(and(mine, inArray(ideas.status, DECIDED))).orderBy(desc(ideas.decidedAt)).all(),
      };
    },

    setImportance(ideaId: string, importance: 1 | 2 | 3): IdeaRow {
      find(ideaId);
      const at = now();
      return db.transaction((tx) => {
        const row = tx.update(ideas).set({ importance }).where(and(eq(ideas.id, ideaId), eq(ideas.ownerId, userId))).returning().get();
        logEvent(tx, ideaId, 'idea.importance_set', { importance }, at);
        return row;
      });
    },

    startResearch(ideaId: string, overrideReason?: string, expectedStatus?: IdeaStatus): GateResult {
      const idea = find(ideaId);
      const status = transitionOrThrow(idea, 'start_research', expectedStatus);
      const all = db.select().from(ideas).where(eq(ideas.ownerId, userId)).all().map(fact);
      const at = now();
      const gate = canStartResearch(fact(idea), all, activeProjectFacts(), at, overrideReason);
      if (!gate.ok) return gate;
      return db.transaction((tx) => {
        const row = tx.update(ideas).set({ status, researchStartedAt: at }).where(eq(ideas.id, ideaId)).returning().get();
        logEvent(tx, ideaId, 'research.started', {}, at);
        logOverrides(tx, ideaId, gate.overridden, overrideReason, at);
        return { ok: true as const, idea: row, overridden: gate.overridden };
      });
    },

    decide(
      ideaId: string,
      input: { verdict: Verdict; rationale: string; rejectedAlternative?: string; revisitAt?: Date; overrideReason?: string; expectedStatus?: IdeaStatus },
    ): GateResult {
      const idea = find(ideaId);
      const rationale = input.rationale.trim();
      if (!rationale) throw new ValidationError('rationale');
      const rejectedAlternative = input.rejectedAlternative?.trim();
      if (input.verdict === 'go' && !rejectedAlternative) throw new ValidationError('rejectedAlternative');
      const status = transitionOrThrow(idea, VERDICT_ACTION[input.verdict], input.expectedStatus);

      let overridden: Violation[] = [];
      if (input.verdict === 'go') {
        const gate = canDecideGo(hasAcceptedBrief(idea), input.overrideReason);
        if (!gate.ok) return gate;
        overridden = gate.overridden;
      }

      const at = now();
      return db.transaction((tx) => {
        const previous = tx
          .select({ id: decisions.id })
          .from(decisions)
          .where(and(eq(decisions.ideaId, ideaId), eq(decisions.ownerId, userId), eq(decisions.status, 'accepted')))
          .all()
          .map((d) => d.id);
        const decisionId = randomUUID();
        tx.insert(decisions)
          .values({
            id: decisionId,
            ownerId: userId,
            ideaId,
            category: 'idea',
            question: 'Bu fikir yapılmalı mı?',
            choice: input.verdict,
            rationale,
            alternatives: JSON.stringify(rejectedAlternative ? [{ name: rejectedAlternative }] : []),
            decidedAt: at,
          })
          .run();
        if (previous.length > 0) {
          tx.update(decisions).set({ status: 'superseded', supersededBy: decisionId }).where(inArray(decisions.id, previous)).run();
        }

        const row = tx
          .update(ideas)
          .set({ status, decidedAt: at, revisitAt: input.verdict === 'parked' ? (input.revisitAt ?? null) : null })
          .where(eq(ideas.id, ideaId))
          .returning()
          .get();
        // Karar verilince bekleyen araştırma dosyası artık kabul edilemez.
        tx.update(suggestions)
          .set({ status: 'expired', resolvedAt: at })
          .where(and(eq(suggestions.ownerId, userId), eq(suggestions.ideaId, ideaId), eq(suggestions.kind, 'research_brief'), eq(suggestions.status, 'pending')))
          .run();
        logEvent(tx, ideaId, 'idea.decided', { verdict: input.verdict, decisionId }, at);
        logOverrides(tx, ideaId, overridden, input.overrideReason, at);
        return { ok: true as const, idea: row, overridden };
      });
    },

    reopen(ideaId: string, reason: string, expectedStatus?: IdeaStatus): IdeaRow {
      const idea = find(ideaId);
      const trimmed = reason.trim();
      if (!trimmed) throw new ValidationError('reason');
      const status = transitionOrThrow(idea, 'reopen', expectedStatus);
      const at = now();
      return db.transaction((tx) => {
        const row = tx
          .update(ideas)
          .set({ status, pooledAt: at, decidedAt: null, revisitAt: null })
          .where(eq(ideas.id, ideaId))
          .returning()
          .get();
        logEvent(tx, ideaId, 'idea.reopened', { reason: trimmed }, at);
        return row;
      });
    },
  };
}
