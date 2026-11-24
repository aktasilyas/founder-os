// Fikir kapısı kuralları (tasarım 4. bölüm). Saf: veritabanı, çerçeve ve saat bilmez; zaman parametre olarak gelir.

export const LIMITS = { maxResearching: 1, maxActiveProjects: 2, cooldownHours: 24, staleDays: 7 } as const;

export type IdeaStatus = 'pool' | 'researching' | 'go' | 'no_go' | 'parked';
export type Verdict = 'go' | 'no_go' | 'parked';
export type IdeaAction = 'start_research' | 'decide_go' | 'decide_no_go' | 'decide_park' | 'reopen';

export interface IdeaFact { id: string; status: IdeaStatus; pooledAt: Date }
export interface ActiveProjectFact { id: string; activatedAt: Date; lastEvidencedCloseAt: Date | null }

export type Violation =
  | { rule: 'K1'; researchingIdeaId: string }
  | { rule: 'K2'; activeCount: number }
  | { rule: 'K3' }
  | { rule: 'K4'; hoursLeft: number }
  | { rule: 'K5'; projectId: string; daysSinceEvidence: number | null };

export type Gate = { ok: true; overridden: Violation[] } | { ok: false; violations: Violation[] };

const HOUR = 3_600_000;
const DAY = 24 * HOUR;

/** İhlal yoksa geçer; ihlal varsa yalnızca boş olmayan bir gerekçe onları istisnaya çevirir. */
function gate(violations: Violation[], overrideReason?: string): Gate {
  if (violations.length === 0) return { ok: true, overridden: [] };
  if (overrideReason?.trim()) return { ok: true, overridden: violations };
  return { ok: false, violations };
}

/** K1, K4, K5 — ihlaller bu sırayla döner. */
export function canStartResearch(
  idea: IdeaFact,
  ideas: readonly IdeaFact[],
  activeProjects: readonly ActiveProjectFact[],
  now: Date,
  overrideReason?: string,
): Gate {
  const violations: Violation[] = [];

  const researching = ideas.filter((i) => i.status === 'researching' && i.id !== idea.id);
  if (researching.length >= LIMITS.maxResearching) {
    violations.push({ rule: 'K1', researchingIdeaId: researching[0].id });
  }

  const remaining = LIMITS.cooldownHours * HOUR - (now.getTime() - idea.pooledAt.getTime());
  if (remaining > 0) violations.push({ rule: 'K4', hoursLeft: Math.ceil(remaining / HOUR) });

  const staleMs = LIMITS.staleDays * DAY;
  for (const p of activeProjects) {
    if (now.getTime() - p.activatedAt.getTime() <= staleMs) continue;
    if (p.lastEvidencedCloseAt === null) {
      violations.push({ rule: 'K5', projectId: p.id, daysSinceEvidence: null });
      continue;
    }
    const since = now.getTime() - p.lastEvidencedCloseAt.getTime();
    if (since > staleMs) violations.push({ rule: 'K5', projectId: p.id, daysSinceEvidence: Math.floor(since / DAY) });
  }

  return gate(violations, overrideReason);
}

/** K3: kabul edilmiş araştırma dosyası olmadan go yok. */
export function canDecideGo(hasAcceptedBrief: boolean, overrideReason?: string): Gate {
  return gate(hasAcceptedBrief ? [] : [{ rule: 'K3' }], overrideReason);
}

/** K2: en fazla iki aktif proje. */
export function canActivateProject(activeProjects: readonly ActiveProjectFact[], overrideReason?: string): Gate {
  const activeCount = activeProjects.length;
  return gate(activeCount >= LIMITS.maxActiveProjects ? [{ rule: 'K2', activeCount }] : [], overrideReason);
}

const TRANSITIONS: Partial<Record<IdeaStatus, Partial<Record<IdeaAction, IdeaStatus>>>> = {
  pool: { start_research: 'researching', decide_no_go: 'no_go', decide_park: 'parked' },
  researching: { decide_go: 'go', decide_no_go: 'no_go', decide_park: 'parked' },
  no_go: { reopen: 'pool' },
  parked: { reopen: 'pool' },
};

/** Fikir durum geçişleri (tasarım 6. bölüm). Geçersiz geçişte null. */
export function nextIdeaStatus(status: IdeaStatus, action: IdeaAction): IdeaStatus | null {
  return TRANSITIONS[status]?.[action] ?? null;
}
