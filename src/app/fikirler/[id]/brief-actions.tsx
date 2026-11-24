'use client';

import { startTransition, useActionState, useState, type FormEvent } from 'react';
import { Button } from '@/components/ui/button';
import { Field, FieldError, FieldLabel } from '@/components/ui/field';
import { Textarea } from '@/components/ui/textarea';
import { t } from '@/ui/messages.tr';
import { acceptBriefAction, rejectBriefAction, type ActionState } from '../actions';

type Run = (prev: ActionState | null, form: FormData) => Promise<ActionState>;

function useSubmit(run: Run) {
  const [state, action, pending] = useActionState(run, null);
  const onSubmit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const data = new FormData(e.currentTarget);
    startTransition(() => action(data));
  };
  return { state, pending, onSubmit };
}

/** Bekleyen dosya için kabul ve gerekçeli ret. Tek birincil eylem: kabul. */
export function BriefActions({ suggestionId }: { suggestionId: string }) {
  const accept = useSubmit(acceptBriefAction);
  const reject = useSubmit(rejectBriefAction);
  const [rejecting, setRejecting] = useState(false);
  const reasonError = reject.state?.ok === false && reject.state.fieldError === 'reason';
  const stale = (accept.state?.ok === false && accept.state.stale) || (reject.state?.ok === false && reject.state.stale);

  return (
    <div className="flex flex-col gap-3">
      {!rejecting && (
        <form onSubmit={accept.onSubmit} className="flex flex-wrap gap-2">
          <input type="hidden" name="suggestionId" value={suggestionId} />
          <Button type="submit" disabled={accept.pending}>
            {t.acceptBrief}
          </Button>
          <Button type="button" variant="ghost" onClick={() => setRejecting(true)}>
            {t.rejectBrief}
          </Button>
        </form>
      )}
      {rejecting && (
        <form onSubmit={reject.onSubmit} className="flex flex-col gap-3 border-l-2 border-border pl-4">
          <input type="hidden" name="suggestionId" value={suggestionId} />
          <Field data-invalid={reasonError || undefined}>
            <FieldLabel htmlFor="reject-reason">{t.rejectReasonLabel}</FieldLabel>
            <Textarea
              id="reject-reason"
              name="reason"
              rows={2}
              required
              placeholder={t.rejectReasonPlaceholder}
              aria-invalid={reasonError || undefined}
            />
            {reasonError && <FieldError>{t.fieldError.reason}</FieldError>}
          </Field>
          <div className="flex gap-2">
            <Button type="submit" variant="outline" disabled={reject.pending}>
              {t.rejectSubmit}
            </Button>
            <Button type="button" variant="ghost" onClick={() => setRejecting(false)}>
              {t.cancel}
            </Button>
          </div>
        </form>
      )}
      {stale && (
        <p role="status" className="text-sm text-destructive">
          {t.briefStale}
        </p>
      )}
    </div>
  );
}
