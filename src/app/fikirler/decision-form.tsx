'use client';

import { startTransition, useActionState, useState } from 'react';
import { Button } from '@/components/ui/button';
import { DialogClose, DialogFooter } from '@/components/ui/dialog';
import { Field, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet } from '@/components/ui/field';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { ToggleGroup, ToggleGroupItem } from '@/components/ui/toggle-group';
import type { IdeaStatus, Verdict } from '@/domain/ideas';
import { t, verdictLabel } from '@/ui/messages.tr';
import { decideIdeaAction, type ActionState } from './actions';
import { OverrideField, ViolationList } from './violations';

/** Tek ekranlık karar formu. Gerekçe boş başlar (tasarım 7. bölüm). */
/** inline: diyalog dışında (inceleme sayfasında) kullanılır; vazgeç düğmesi olmaz. */
export function DecisionForm({
  ideaId,
  status,
  verdicts,
  onDone,
  inline,
}: {
  ideaId: string;
  status: IdeaStatus;
  verdicts: Verdict[];
  onDone?: () => void;
  inline?: boolean;
}) {
  const [verdict, setVerdict] = useState<Verdict>(verdicts[0]);
  const [state, action, pending] = useActionState(async (prev: ActionState | null, form: FormData) => {
    const result = await decideIdeaAction(prev, form);
    if (result.ok) onDone?.();
    return result;
  }, null);
  const failed = state?.ok === false ? state : null;
  const fieldError = failed?.fieldError;
  const blocked = failed?.violations?.length ? failed.violations : null;

  const submit = (
    <Button type="submit" disabled={pending}>
      {verdict === 'go' && blocked ? t.overrideLabel : t.decisionSubmit}
    </Button>
  );

  return (
    <form
      // action= yerine onSubmit: React 19 gönderimden sonra formu sıfırlar; engelde yazılanlar kaybolmasın.
      onSubmit={(e) => {
        e.preventDefault();
        const data = new FormData(e.currentTarget);
        startTransition(() => action(data));
      }}
      className="flex flex-col gap-4"
    >
      <input type="hidden" name="ideaId" value={ideaId} />
      <input type="hidden" name="verdict" value={verdict} />
      <input type="hidden" name="expectedStatus" value={status} />
      <FieldGroup>
        <FieldSet>
          <FieldLegend variant="label">{t.decisionVerdictLegend}</FieldLegend>
          <ToggleGroup
            variant="outline"
            spacing={0}
            value={[verdict]}
            onValueChange={(vals) => vals[0] && setVerdict(vals[0] as Verdict)}
          >
            {verdicts.map((v) => (
              <ToggleGroupItem key={v} value={v}>
                {verdictLabel[v]}
              </ToggleGroupItem>
            ))}
          </ToggleGroup>
          {!verdicts.includes('go') && <FieldDescription>{t.decisionGoOnlyFromResearch}</FieldDescription>}
        </FieldSet>

        <Field data-invalid={fieldError === 'rationale' || undefined}>
          <FieldLabel htmlFor={`rationale-${ideaId}`}>{t.decisionRationaleLabel}</FieldLabel>
          <Textarea
            id={`rationale-${ideaId}`}
            name="rationale"
            rows={3}
            required
            placeholder={t.decisionRationalePlaceholder}
            aria-invalid={fieldError === 'rationale' || undefined}
          />
          {fieldError === 'rationale' && <FieldError>{t.fieldError.rationale}</FieldError>}
        </Field>

        {verdict === 'go' && (
          <Field data-invalid={fieldError === 'rejectedAlternative' || undefined}>
            <FieldLabel htmlFor={`rejected-${ideaId}`}>{t.decisionRejectedLabel}</FieldLabel>
            <Input
              id={`rejected-${ideaId}`}
              name="rejectedAlternative"
              required
              placeholder={t.decisionRejectedPlaceholder}
              aria-invalid={fieldError === 'rejectedAlternative' || undefined}
            />
            {fieldError === 'rejectedAlternative' && <FieldError>{t.fieldError.rejectedAlternative}</FieldError>}
          </Field>
        )}

        {verdict === 'parked' && (
          <Field>
            <FieldLabel htmlFor={`revisit-${ideaId}`}>{t.decisionRevisitLabel}</FieldLabel>
            <Input id={`revisit-${ideaId}`} name="revisitAt" type="date" />
          </Field>
        )}

        {verdict === 'go' && blocked && (
          <>
            <ViolationList violations={blocked} />
            <OverrideField id={`decide-override-${ideaId}`} />
          </>
        )}
        {failed?.stale && <p role="status" className="text-sm text-destructive">{t.staleIdea}</p>}
      </FieldGroup>

      {inline ? (
        <div className="flex">{submit}</div>
      ) : (
        <DialogFooter>
          <DialogClose render={<Button type="button" variant="ghost" />}>{t.cancel}</DialogClose>
          {submit}
        </DialogFooter>
      )}
    </form>
  );
}
