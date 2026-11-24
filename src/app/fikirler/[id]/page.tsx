import Link from 'next/link';
import { notFound } from 'next/navigation';
import { connection } from 'next/server';
import { Suspense } from 'react';
import { Badge } from '@/components/ui/badge';
import { getDb, LOCAL_USER_ID } from '@/db/client';
import { briefService } from '@/services/briefs';
import { ideaService } from '@/services/ideas';
import { researchHandoffPrompt, t } from '@/ui/messages.tr';
import { CopyButton } from '../copy-button';
import { DecisionForm } from '../decision-form';
import { BriefActions } from './brief-actions';
import { BriefView } from './brief-view';

const dateFmt = new Intl.DateTimeFormat('tr-TR', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });

export default function ReviewPage({ params }: PageProps<'/fikirler/[id]'>) {
  return (
    <main id="icerik" className="mx-auto flex w-full max-w-3xl flex-col gap-8 px-6 py-10">
      <Link href="/fikirler" className="self-start text-sm text-muted-foreground hover:text-foreground">
        {t.backToIdeas}
      </Link>
      <Suspense fallback={<p className="text-sm text-muted-foreground">{t.loading}</p>}>
        <Review params={params} />
      </Suspense>
    </main>
  );
}

async function Review({ params }: { params: PageProps<'/fikirler/[id]'>['params'] }) {
  const { id } = await params;
  // better-sqlite3 eşzamanlıdır; okuma istek anında yapılsın.
  await connection();
  const db = getDb();
  const { researching, pool, decided } = ideaService(db, LOCAL_USER_ID).list();
  const idea = [...researching, ...pool, ...decided].find((i) => i.id === id);
  if (!idea) notFound();

  const briefs = briefService(db, LOCAL_USER_ID);
  // Araştırmadaki fikirde yalnızca bu turun dosyası güncel sayılır (K3 ile aynı kapsam).
  const latest = briefs.latestForIdea(idea.id, idea.status === 'researching' ? idea.researchStartedAt : null);
  const rejectReason = latest?.status === 'rejected' ? briefs.rejectReason(latest.id) : null;
  const canDecide = idea.status === 'researching' && latest?.status === 'accepted';
  const needsAgent = idea.status === 'researching' && (!latest || latest.status === 'rejected' || latest.status === 'expired');

  return (
    <>
      <header className="flex flex-col gap-2">
        <h1 className="text-2xl font-semibold tracking-tight break-words">{idea.title}</h1>
        {idea.pitch && <p className="text-muted-foreground break-words">{idea.pitch}</p>}
      </header>

      {!latest && (
        <section className="flex flex-col gap-3">
          <p className="text-sm">{t.briefNone}</p>
          {needsAgent && (
            <>
              <p className="text-sm text-muted-foreground">{t.briefNoneHint}</p>
              <CopyButton text={researchHandoffPrompt(idea.id)} label={t.handToAgent} />
            </>
          )}
        </section>
      )}

      {latest && (
        <>
          <div className="flex flex-wrap items-center gap-2 border-b-2 border-foreground pb-3">
            <h2 className="text-lg font-semibold">{t.briefTitle}</h2>
            <Badge variant="secondary">{t.aiSuggestion}</Badge>
            <Badge variant={latest.status === 'pending' ? 'default' : 'outline'}>{t.briefStatus[latest.status]}</Badge>
            <span className="ml-auto text-xs text-muted-foreground">{t.briefSource(latest.source, dateFmt.format(latest.createdAt))}</span>
          </div>

          {rejectReason && (
            <p className="text-sm">
              <span className="text-muted-foreground">{t.rejectReasonLabel}</span> {rejectReason}
            </p>
          )}

          <BriefView brief={latest.brief} />

          {latest.status === 'pending' && idea.status === 'researching' && <BriefActions suggestionId={latest.id} />}

          {needsAgent && <CopyButton text={researchHandoffPrompt(idea.id)} label={t.handToAgent} />}

          {canDecide && (
            <section aria-labelledby="h-decision" className="flex flex-col gap-4 border-t-2 border-foreground pt-6">
              <h2 id="h-decision" className="text-lg font-semibold">
                {t.decisionTitle}
              </h2>
              <p className="text-sm text-muted-foreground">{t.decideAfterAccept}</p>
              <DecisionForm ideaId={idea.id} status={idea.status} verdicts={['go', 'no_go', 'parked']} inline />
            </section>
          )}
        </>
      )}
    </>
  );
}
