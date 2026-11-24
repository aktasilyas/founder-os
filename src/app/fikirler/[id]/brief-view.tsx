import type { ReactNode } from 'react';
import { Badge } from '@/components/ui/badge';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import type { ResearchBrief } from '@/domain/brief';
import { sourceLabel, t } from '@/ui/messages.tr';

const SAFE_URL = /^https?:\/\//i;

/** Kaynak linki: yalnızca http(s) link olarak basılır; şema doğrulamasına ek savunma. */
function Source({ url, accessedAt }: { url: string; accessedAt: string }) {
  return (
    <span className="flex flex-col gap-0.5">
      {SAFE_URL.test(url) ? (
        <a
          href={url}
          title={url}
          target="_blank"
          rel="noopener noreferrer"
          className="break-all text-primary underline underline-offset-2 hover:no-underline"
        >
          {sourceLabel(url)}
        </a>
      ) : (
        <span className="break-all">{url}</span>
      )}
      <span className="text-xs text-muted-foreground tabular-nums">{t.briefAccessed(accessedAt)}</span>
    </span>
  );
}

function Block({ title, children, aside }: { title: string; children: ReactNode; aside?: ReactNode }) {
  return (
    <section className="flex flex-col gap-3">
      <h2 className="flex items-center gap-2 border-b border-border pb-2 text-sm font-semibold">
        {title}
        {aside}
      </h2>
      {children}
    </section>
  );
}

function Rows<T>({ items, head, cells }: { items: T[]; head: string[]; cells: (item: T) => ReactNode[] }) {
  if (items.length === 0) return <p className="text-sm text-muted-foreground">{t.briefEmptyList}</p>;
  return (
    <Table>
      <TableHeader>
        <TableRow>
          {head.map((h) => (
            <TableHead key={h}>{h}</TableHead>
          ))}
        </TableRow>
      </TableHeader>
      <TableBody>
        {items.map((item, i) => (
          <TableRow key={i}>
            {cells(item).map((c, j) => (
              <TableCell key={j} className="align-top whitespace-normal">
                {c}
              </TableCell>
            ))}
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}

function Bullets({ items }: { items: string[] }) {
  if (items.length === 0) return <p className="text-sm text-muted-foreground">{t.briefEmptyList}</p>;
  return (
    <ul className="flex list-disc flex-col gap-1 pl-5 text-sm">
      {items.map((x, i) => (
        <li key={i} className="break-words">
          {x}
        </li>
      ))}
    </ul>
  );
}

/** Ajanın araştırma dosyası. Ajan çıktısı olduğu için en üstte "AI önerisi" etiketi taşır. */
export function BriefView({ brief }: { brief: ResearchBrief }) {
  const r = brief.recommendation;
  return (
    <div className="flex flex-col gap-8">
      <Block title={t.briefSummary}>
        <p className="max-w-prose text-base leading-relaxed break-words">{brief.summary}</p>
      </Block>

      <Block title={t.briefProblem}>
        <dl className="grid grid-cols-[max-content_1fr] gap-x-6 gap-y-2 text-sm">
          <dt className="text-muted-foreground">{t.briefWho}</dt>
          <dd className="break-words">{brief.problem.who}</dd>
          <dt className="text-muted-foreground">{t.briefPain}</dt>
          <dd className="break-words">{brief.problem.pain}</dd>
          <dt className="text-muted-foreground">{t.briefAlternatives}</dt>
          <dd className="break-words">{brief.problem.currentAlternatives.join(', ') || '—'}</dd>
        </dl>
      </Block>

      <Block title={t.briefDemand}>
        <Rows
          items={brief.demandSignals}
          head={[t.colClaim, t.colStrength, t.colSource]}
          cells={(d) => [d.claim, t.strength[d.strength], <Source key="s" url={d.sourceUrl} accessedAt={d.accessedAt} />]}
        />
      </Block>

      <Block title={t.briefCompetitors}>
        <Rows
          items={brief.competitors}
          head={[t.colName, t.colPricing, t.colGaps, t.colSource]}
          cells={(c) => [c.name, c.pricing ?? '—', c.gaps.join('; ') || '—', <Source key="s" url={c.sourceUrl} accessedAt={c.accessedAt} />]}
        />
      </Block>

      <Block title={t.briefComplaints}>
        <Rows
          items={brief.complaints}
          head={[t.colTheme, t.colParaphrase, t.colSource]}
          cells={(c) => [c.theme, c.paraphrase, <Source key="s" url={c.sourceUrl} accessedAt={c.accessedAt} />]}
        />
      </Block>

      <Block title={t.briefRegulatory} aside={<span className="font-normal text-muted-foreground">{t.briefRegulatoryNote}</span>}>
        <Rows
          items={brief.regulatory}
          head={[t.colTopic, t.colRisk, t.colMitigation, t.colSource]}
          cells={(g) => [g.topic, g.risk, g.mitigation, <Source key="s" url={g.sourceUrl} accessedAt={g.accessedAt} />]}
        />
      </Block>

      <Block title={t.briefTrends} aside={<Badge variant="outline">{t.weakSignal}</Badge>}>
        <Rows
          items={brief.trends}
          head={[t.colTerm, t.colDirection, t.colSource]}
          cells={(x) => [x.term, t.direction[x.direction], <Source key="s" url={x.sourceUrl} accessedAt={x.accessedAt} />]}
        />
      </Block>

      <Block title={t.briefPlatforms}>
        <Rows items={brief.platformOptions} head={[t.colPlatform, t.colWhy, t.colTradeoff]} cells={(p) => [p.platform, p.why, p.tradeoff]} />
      </Block>

      <Block title={t.briefRisks}>
        <Bullets items={brief.risks} />
      </Block>

      <Block title={t.briefOpenQuestions}>
        <Bullets items={brief.openQuestions} />
      </Block>

      <details className="text-sm">
        <summary className="cursor-pointer font-semibold">{t.briefSearchLog(brief.searchLog.length)}</summary>
        <div className="pt-3">
          <Bullets items={brief.searchLog} />
        </div>
      </details>

      <aside aria-label={t.aiSuggestion} className="flex flex-col gap-2 rounded-lg border border-dashed border-primary/50 bg-muted/50 p-4">
        <div className="flex flex-wrap items-center gap-2">
          <Badge variant="secondary">{t.aiSuggestion}</Badge>
          <span className="font-semibold">{t.recommendationVerdict[r.verdict]}</span>
          <span className="text-sm text-muted-foreground">{t.confidence[r.confidence]}</span>
        </div>
        <p className="max-w-prose text-sm break-words">{r.rationale}</p>
      </aside>
    </div>
  );
}
