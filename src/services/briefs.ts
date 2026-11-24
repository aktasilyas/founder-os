// Araştırma dosyası servisi: ajan önerisini doğrular, "öneri" olarak yazar; kabul/ret yalnızca kullanıcıdan gelir (K7).
import { randomUUID } from 'node:crypto';
import { and, desc, eq, gte, sql } from 'drizzle-orm';
import type { Db } from '@/db/client';
import { events, ideas, suggestions } from '@/db/schema';
import { parseBrief, validateBrief, type BriefIssue, type ResearchBrief } from '@/domain/brief';
import { NotFoundError, ValidationError } from './ideas';

export class BriefStateError extends Error {
  constructor(readonly suggestionId: string, readonly status: string) {
    super(`brief ${suggestionId} is ${status}, not pending`);
    this.name = 'BriefStateError';
  }
}

export type BriefRow = {
  id: string;
  ideaId: string;
  status: 'pending' | 'accepted' | 'rejected' | 'expired';
  source: string;
  brief: ResearchBrief;
  createdAt: Date;
  resolvedAt: Date | null;
};

type SuggestionRow = typeof suggestions.$inferSelect;
type Tx = Parameters<Parameters<Db['transaction']>[0]>[0];

const KIND = 'research_brief';
export const AGENT_UNKNOWN = 'agent:unknown';

const toRow = (s: SuggestionRow): BriefRow => ({
  id: s.id,
  ideaId: s.ideaId as string,
  status: s.status,
  source: s.source,
  brief: JSON.parse(s.payload) as ResearchBrief,
  createdAt: s.createdAt,
  resolvedAt: s.resolvedAt,
});

/** Aynı fikrin bekleyen dosyalarını "expired" yapar. (ideaService.decide aynısını kendi transaction'ında yapar.) */
function expirePendingBriefs(tx: Tx, userId: string, ideaId: string, at: Date) {
  tx.update(suggestions)
    .set({ status: 'expired', resolvedAt: at })
    .where(and(eq(suggestions.ownerId, userId), eq(suggestions.ideaId, ideaId), eq(suggestions.kind, KIND), eq(suggestions.status, 'pending')))
    .run();
}

export function briefService(db: Db, userId: string, now: () => Date = () => new Date()) {
  const find = (suggestionId: string): SuggestionRow => {
    const row = db
      .select()
      .from(suggestions)
      .where(and(eq(suggestions.id, suggestionId), eq(suggestions.ownerId, userId), eq(suggestions.kind, KIND)))
      .get();
    if (!row) throw new NotFoundError(suggestionId);
    return row;
  };

  const pendingOrThrow = (row: SuggestionRow) => {
    if (row.status !== 'pending') throw new BriefStateError(row.id, row.status);
  };

  const logEvent = (tx: Tx, ideaId: string, actor: 'user' | 'agent', type: string, payload: object, at: Date) =>
    tx.insert(events).values({ ownerId: userId, ideaId, actor, type, payload: JSON.stringify(payload), createdAt: at }).run();

  const resolve = (row: SuggestionRow, status: 'accepted' | 'rejected', type: string, payload: object): BriefRow => {
    const at = now();
    return db.transaction((tx) => {
      const updated = tx.update(suggestions).set({ status, resolvedAt: at }).where(eq(suggestions.id, row.id)).returning().get();
      logEvent(tx, row.ideaId as string, 'user', type, payload, at);
      return toRow(updated);
    });
  };

  return {
    submit(input: unknown, source: string): { ok: true; suggestionId: string } | { ok: false; issues: BriefIssue[] } {
      const parsed = parseBrief(input);
      if (!parsed.ok) return parsed;
      const researching = db
        .select({ id: ideas.id })
        .from(ideas)
        .where(and(eq(ideas.ownerId, userId), eq(ideas.status, 'researching')))
        .all()
        .map((i) => i.id);
      const issues = validateBrief(parsed.brief, researching);
      if (issues.length > 0) return { ok: false, issues };

      const src = source.trim() || AGENT_UNKNOWN;
      const ideaId = parsed.brief.ideaId;
      const at = now();
      return db.transaction((tx) => {
        expirePendingBriefs(tx, userId, ideaId, at);
        const suggestionId = randomUUID();
        tx.insert(suggestions)
          .values({ id: suggestionId, ownerId: userId, ideaId, kind: KIND, payload: JSON.stringify(parsed.brief), source: src, createdAt: at })
          .run();
        logEvent(tx, ideaId, src.startsWith('agent:') ? 'agent' : 'user', 'brief.submitted', { suggestionId, source: src }, at);
        return { ok: true as const, suggestionId };
      });
    },

    /** since: araştırma turunun başı; verilirse önceki turların dosyaları sayılmaz (K3 ile aynı kapsam). */
    latestForIdea(ideaId: string, since?: Date | null): BriefRow | null {
      const row = db
        .select()
        .from(suggestions)
        .where(
          and(
            eq(suggestions.ownerId, userId),
            eq(suggestions.ideaId, ideaId),
            eq(suggestions.kind, KIND),
            since ? gte(suggestions.createdAt, since) : undefined,
          ),
        )
        .orderBy(desc(suggestions.createdAt), desc(sql`rowid`))
        .get();
      return row ? toRow(row) : null;
    },

    /** Reddedilmiş dosyanın gerekçesi (olay kaydından); reddedilmemişse null. */
    rejectReason(suggestionId: string): string | null {
      const row = find(suggestionId);
      if (row.status !== 'rejected') return null;
      const rejected = db
        .select({ payload: events.payload })
        .from(events)
        .where(and(eq(events.ownerId, userId), eq(events.ideaId, row.ideaId as string), eq(events.type, 'brief.rejected')))
        .all()
        .map((e) => JSON.parse(e.payload) as { suggestionId?: string; reason?: string })
        .find((p) => p.suggestionId === suggestionId);
      return rejected?.reason ?? null;
    },

    accept(suggestionId: string): BriefRow {
      const row = find(suggestionId);
      pendingOrThrow(row);
      return resolve(row, 'accepted', 'brief.accepted', { suggestionId });
    },

    reject(suggestionId: string, reason: string): BriefRow {
      const trimmed = reason.trim();
      if (!trimmed) throw new ValidationError('reason');
      const row = find(suggestionId);
      pendingOrThrow(row);
      return resolve(row, 'rejected', 'brief.rejected', { suggestionId, reason: trimmed });
    },
  };
}
