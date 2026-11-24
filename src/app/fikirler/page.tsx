import { connection } from 'next/server';
import { Suspense } from 'react';
import { getDb, LOCAL_USER_ID } from '@/db/client';
import { LIMITS } from '@/domain/ideas';
import { briefService } from '@/services/briefs';
import { ideaService, type IdeaRow as Row } from '@/services/ideas';
import { ageText, cooldownText, revisitText, t } from '@/ui/messages.tr';
import { CaptureForm } from './capture-form';
import { IdeaRow, type IdeaView } from './idea-row';

const HOUR = 3_600_000;
const dateFmt = new Intl.DateTimeFormat('tr-TR', { day: 'numeric', month: 'short', timeZone: 'UTC' });

type BriefLookup = (row: Row) => IdeaView['brief'];

function view(row: Row, now: Date, briefOf: BriefLookup): IdeaView {
  const base = { id: row.id, title: row.title, pitch: row.pitch, importance: row.importance as 1 | 2 | 3, status: row.status };
  if (row.status === 'pool') {
    const ageHours = (now.getTime() - row.pooledAt.getTime()) / HOUR;
    const hoursLeft = Math.ceil(LIMITS.cooldownHours - ageHours);
    return hoursLeft > 0
      ? { ...base, note: cooldownText(hoursLeft), cooling: true }
      : { ...base, note: ageText(ageHours), cooling: false };
  }
  if (row.status === 'researching') {
    const note = ageText((now.getTime() - (row.researchStartedAt ?? now).getTime()) / HOUR);
    return { ...base, note, cooling: false, brief: briefOf(row) };
  }
  if (row.status === 'parked' && row.revisitAt) {
    return { ...base, note: revisitText(dateFmt.format(row.revisitAt)), cooling: false };
  }
  if (row.status === 'go' && !row.projectId) return { ...base, note: t.queued, cooling: false };
  return { ...base, note: row.decidedAt ? dateFmt.format(row.decidedAt) : '', cooling: false };
}

function Section({ id, title, count, rows, empty, now, briefOf }: { id: string; title: string; count: string; rows: Row[]; empty: string; now: Date; briefOf: BriefLookup }) {
  return (
    <section aria-labelledby={id} className="flex flex-col">
      <h2 id={id} className="flex items-baseline gap-2 border-b border-border pb-2 text-sm font-semibold">
        {title}
        <span className="font-normal tabular-nums text-muted-foreground">{count}</span>
      </h2>
      {rows.length === 0 ? (
        <p className="py-4 text-sm text-muted-foreground">{empty}</p>
      ) : (
        <ul className="flex flex-col divide-y divide-border">
          {rows.map((r) => (
            <IdeaRow key={r.id} idea={view(r, now, briefOf)} />
          ))}
        </ul>
      )}
    </section>
  );
}

export default function IdeasPage() {
  return (
    <main id="icerik" className="mx-auto flex w-full max-w-3xl flex-col gap-10 px-6 py-10">
      <h1 className="sr-only">{t.pageTitle}</h1>
      <CaptureForm />
      <Suspense fallback={<p className="text-sm text-muted-foreground">{t.loading}</p>}>
        <IdeaSections />
      </Suspense>
    </main>
  );
}

async function IdeaSections() {
  // better-sqlite3 eşzamanlıdır; okuma derleme anında değil istek anında yapılsın.
  await connection();
  const now = new Date();
  const db = getDb();
  const { researching, pool, decided } = ideaService(db, LOCAL_USER_ID).list();
  const briefs = briefService(db, LOCAL_USER_ID);
  // Yalnızca bu araştırma turunun dosyası; önceki turun kabulü K3'ü karşılamaz, burada da sayılmaz.
  const briefOf: BriefLookup = (row) => briefs.latestForIdea(row.id, row.researchStartedAt)?.status ?? null;

  return (
    <>
      <Section
        id="h-researching"
        briefOf={briefOf}
        title={t.sectionResearching}
        count={`${researching.length}/${LIMITS.maxResearching}`}
        rows={researching}
        empty={t.emptyResearching}
        now={now}
      />
      <Section id="h-pool" briefOf={briefOf} title={t.sectionPool} count={String(pool.length)} rows={pool} empty={t.emptyPool} now={now} />
      <Section id="h-decided" briefOf={briefOf} title={t.sectionDecided} count={String(decided.length)} rows={decided} empty={t.emptyDecided} now={now} />
    </>
  );
}
