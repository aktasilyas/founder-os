// Araştırma dosyası şeması ve doğrulaması (tasarım 7. bölüm). Saf: yalnızca zod.
import { z } from 'zod';

const nonBlank = (message: string) => z.string().refine((s) => s.trim().length > 0, { message });

/**
 * Kaynak linki: http(s) şeması, ayrıştırılabilir adres, içinde nokta olan alan adı.
 * javascript:, data:, "https://" ve "https://ornek" reddedilir. new URL saf bir ayrıştırıcıdır.
 */
function isFullHttpUrl(value: string): boolean {
  if (/\s/.test(value)) return false;
  try {
    const url = new URL(value);
    return (url.protocol === 'http:' || url.protocol === 'https:') && url.hostname.includes('.');
  } catch {
    return false;
  }
}

const SourceUrl = z.string().refine(isFullHttpUrl, { message: 'Kaynak linki http(s) ile başlayan tam bir adres olmalı' });
const AccessedAt = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, { message: 'Erişim tarihi YYYY-AA-GG biçiminde olmalı' });

const Sourced = z.object({ sourceUrl: SourceUrl, accessedAt: AccessedAt });

export const ResearchBrief = z.object({
  ideaId: z.string(),
  summary: nonBlank('Özet boş olamaz'),
  problem: z.object({ who: z.string(), pain: z.string(), currentAlternatives: z.array(z.string()) }),
  demandSignals: z.array(Sourced.extend({ claim: z.string(), strength: z.enum(['weak', 'medium', 'strong']) })),
  trends: z.array(Sourced.extend({ term: z.string(), direction: z.enum(['up', 'flat', 'down', 'unknown']) })),
  competitors: z.array(Sourced.extend({ name: z.string(), pricing: z.string().optional(), gaps: z.array(z.string()) })),
  complaints: z.array(Sourced.extend({ theme: z.string(), paraphrase: z.string() })),
  regulatory: z.array(Sourced.extend({ topic: z.string(), risk: z.string(), mitigation: z.string() })), // KVKK dahil
  platformOptions: z.array(z.object({ platform: z.string(), why: z.string(), tradeoff: z.string() })),
  risks: z.array(z.string()),
  openQuestions: z.array(z.string()),
  recommendation: z.object({
    verdict: z.enum(['go', 'no_go', 'park']),
    rationale: nonBlank('Öneri gerekçesi boş olamaz'),
    confidence: z.enum(['low', 'medium', 'high']),
  }),
  searchLog: z.array(z.string()), // yapılan sorgular; "bulunamadı" iddiasının dayanağı
});
export type ResearchBrief = z.infer<typeof ResearchBrief>;

export type BriefIssue = { path: string; message: string };

export function parseBrief(input: unknown): { ok: true; brief: ResearchBrief } | { ok: false; issues: BriefIssue[] } {
  const r = ResearchBrief.safeParse(input);
  if (r.success) return { ok: true, brief: r.data };
  return { ok: false, issues: r.error.issues.map((i) => ({ path: i.path.map(String).join('.'), message: i.message })) };
}

const MIN_COMPETITORS = 2;
const MIN_QUERIES = 3;

/** Şemadan sonraki iş kuralları. Boş liste = geçerli. */
export function validateBrief(brief: ResearchBrief, researchingIdeaIds: readonly string[]): BriefIssue[] {
  const issues: BriefIssue[] = [];
  if (!researchingIdeaIds.includes(brief.ideaId)) issues.push({ path: 'ideaId', message: 'Bu fikir araştırmada değil' });
  if (brief.competitors.length < MIN_COMPETITORS && brief.searchLog.length < MIN_QUERIES) {
    issues.push({ path: 'competitors', message: 'En az 2 rakip ya da en az 3 arama sorgusu gerekli' });
  }
  return issues;
}
