'use client';

import Link from 'next/link';
import { startTransition, useActionState, useState, type FormEvent } from 'react';
import { Badge } from '@/components/ui/badge';
import { Button, buttonVariants } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { Field, FieldError, FieldLabel } from '@/components/ui/field';
import { Textarea } from '@/components/ui/textarea';
import type { IdeaStatus, Verdict } from '@/domain/ideas';
import { researchHandoffPrompt, t, verdictLabel } from '@/ui/messages.tr';
import { reopenIdeaAction, startResearchAction, type ActionState } from './actions';
import { CopyButton } from './copy-button';
import { DecisionForm } from './decision-form';
import { ImportanceDots, type Importance } from './importance';
import { OverrideActions, OverrideField, ViolationList } from './violations';

export type IdeaView = {
  id: string;
  title: string;
  pitch: string;
  importance: Importance;
  status: IdeaStatus;
  /** Satırın sağındaki kısa durum notu: yaş, bekleme, yeniden bakma tarihi. */
  note: string;
  /** K4 beklemesi sürüyor mu (not vurgulanır). */
  cooling: boolean;
  /** Araştırmadaki fikrin son dosyasının durumu; dosya yoksa null. */
  brief?: 'pending' | 'accepted' | 'rejected' | 'expired' | null;
};

type Run = (prev: ActionState | null, form: FormData) => Promise<ActionState>;

/** action= yerine onSubmit: React 19 gönderimden sonra formu sıfırlar; engelde yazılanlar kaybolmasın. */
function useSubmit(run: Run) {
  const [state, action, pending] = useActionState(run, null);
  const onSubmit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const data = new FormData(e.currentTarget);
    startTransition(() => action(data));
  };
  return { state, pending, onSubmit };
}

export function IdeaRow({ idea }: { idea: IdeaView }) {
  return (
    <li className="flex flex-col gap-3 py-4">
      <div className="flex flex-wrap items-baseline gap-x-4 gap-y-2">
        <div className="flex min-w-0 flex-1 flex-col gap-0.5">
          <span className="break-words text-base font-medium">{idea.title}</span>
          {idea.pitch && <span className="break-words text-sm text-muted-foreground">{idea.pitch}</span>}
        </div>
        <ImportanceDots value={idea.importance} />
        <span className={idea.cooling ? 'text-sm tabular-nums text-foreground' : 'text-sm tabular-nums text-muted-foreground'}>
          {idea.note}
        </span>
      </div>
      {idea.status === 'pool' && <PoolActions idea={idea} />}
      {idea.status === 'researching' && <ResearchActions idea={idea} />}
      {(idea.status === 'go' || idea.status === 'no_go' || idea.status === 'parked') && <DecidedActions idea={idea} />}
    </li>
  );
}

function PoolActions({ idea }: { idea: IdeaView }) {
  const { state, pending, onSubmit } = useSubmit(startResearchAction);
  // Vazgeçilen engel sonucu saklanır; yeni bir gönderim yeni durum nesnesi üretir ve paneli yeniden açar.
  const [dismissed, setDismissed] = useState<ActionState | null>(null);
  const blocked = state !== dismissed && state?.ok === false && state.violations?.length ? state.violations : null;
  const formId = `research-${idea.id}`;
  // Karar diyaloğu formun dışında: portal içindeki form olayları React ağacında üst forma kabarcıklanır.
  return (
    <div className="flex flex-col gap-3">
      {!blocked && (
        <div className="flex flex-wrap gap-2">
          <Button type="submit" form={formId} size="sm" disabled={pending}>
            {t.startResearch}
          </Button>
          <DecideButton idea={idea} verdicts={['no_go', 'parked']} />
        </div>
      )}
      <form id={formId} onSubmit={onSubmit} className="contents">
        <input type="hidden" name="ideaId" value={idea.id} />
        <input type="hidden" name="expectedStatus" value={idea.status} />
        {blocked && (
          <div className="flex flex-col gap-3 border-l-2 border-primary pl-4">
            <ViolationList violations={blocked} />
            <OverrideField id={`research-override-${idea.id}`} />
            <OverrideActions pending={pending} onCancel={() => setDismissed(state)} />
          </div>
        )}
      </form>
      {state?.ok === false && state.stale && <p role="status" className="text-sm text-destructive">{t.staleIdea}</p>}
    </div>
  );
}

const BRIEF_NOTE = { pending: t.briefArrived, accepted: t.briefAccepted, rejected: t.briefRejected, expired: t.briefWaiting } as const;

/** Araştırmadaki satır: tek birincil eylem dosya durumuna göre değişir (hedef 7). */
function ResearchActions({ idea }: { idea: IdeaView }) {
  const brief = idea.brief ?? null;
  const reviewHref = `/fikirler/${idea.id}`;
  return (
    <div className="flex flex-col gap-2">
      <span className="text-sm text-muted-foreground">{brief ? BRIEF_NOTE[brief] : t.briefWaiting}</span>
      <div className="flex flex-wrap items-start gap-2">
        {brief === 'pending' || brief === 'accepted' ? (
          <Link href={reviewHref} className={buttonVariants({ size: 'sm' })}>
            {brief === 'pending' ? t.review : t.decide}
          </Link>
        ) : (
          <CopyButton text={researchHandoffPrompt(idea.id)} label={t.handToAgent} />
        )}
        {brief === 'accepted' ? null : <DecideButton idea={idea} verdicts={['go', 'no_go', 'parked']} />}
      </div>
    </div>
  );
}

function DecideButton({ idea, verdicts, primary }: { idea: IdeaView; verdicts: Verdict[]; primary?: boolean }) {
  const [open, setOpen] = useState(false);
  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger render={<Button type="button" size="sm" variant={primary ? 'default' : 'ghost'} className="self-start" />}>
        {t.decide}
      </DialogTrigger>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>{t.decisionTitle}</DialogTitle>
          <DialogDescription>{idea.title}</DialogDescription>
        </DialogHeader>
        <DecisionForm ideaId={idea.id} status={idea.status} verdicts={verdicts} onDone={() => setOpen(false)} />
      </DialogContent>
    </Dialog>
  );
}

function DecidedActions({ idea }: { idea: IdeaView }) {
  const [open, setOpen] = useState(false);
  const { state, pending, onSubmit } = useSubmit(async (prev, form) => {
    const result = await reopenIdeaAction(prev, form);
    if (result.ok) setOpen(false);
    return result;
  });
  const reasonError = state?.ok === false && state.fieldError === 'reason';
  const verdict = idea.status as Verdict;

  if (idea.status === 'go') {
    return (
      <div className="flex gap-2">
        <Badge>{verdictLabel.go}</Badge>
      </div>
    );
  }

  return (
    <div className="flex flex-col gap-3">
      <div className="flex flex-wrap items-center gap-2">
        <Badge variant="secondary">{verdictLabel[verdict]}</Badge>
        {!open && (
          <Button type="button" size="sm" variant="ghost" onClick={() => setOpen(true)}>
            {t.reopen}
          </Button>
        )}
      </div>
      {open && (
        <form onSubmit={onSubmit} className="flex flex-col gap-3 border-l-2 border-border pl-4">
          <input type="hidden" name="ideaId" value={idea.id} />
        <input type="hidden" name="expectedStatus" value={idea.status} />
          <Field data-invalid={reasonError || undefined}>
            <FieldLabel htmlFor={`reopen-${idea.id}`}>{t.reopenReasonLabel}</FieldLabel>
            <Textarea id={`reopen-${idea.id}`} name="reason" rows={2} required aria-invalid={reasonError || undefined} />
            {reasonError && <FieldError>{t.fieldError.reason}</FieldError>}
          </Field>
          <div className="flex gap-2">
            <Button type="submit" size="sm" disabled={pending}>
              {t.reopenSubmit}
            </Button>
            <Button type="button" size="sm" variant="ghost" onClick={() => setOpen(false)}>
              {t.cancel}
            </Button>
          </div>
          {state?.ok === false && state.stale && <p role="status" className="text-sm text-destructive">{t.staleIdea}</p>}
        </form>
      )}
    </div>
  );
}
