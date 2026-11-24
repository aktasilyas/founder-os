'use client';

import { useActionState, useState } from 'react';
import { Button } from '@/components/ui/button';
import { Field, FieldError, FieldLabel } from '@/components/ui/field';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { t } from '@/ui/messages.tr';
import { captureIdeaAction } from './actions';
import { ImportancePicker, type Importance } from './importance';

export function CaptureForm() {
  const [state, action, pending] = useActionState(captureIdeaAction, null);
  const [importance, setImportance] = useState<Importance>(2);
  const [showPitch, setShowPitch] = useState(false);
  const titleError = state?.ok === false && state.fieldError === 'title';

  return (
    <form
      action={action}
      className="flex flex-col gap-3 border-b-2 border-foreground pb-4"
    >
      <Field data-invalid={titleError || undefined}>
        <FieldLabel htmlFor="capture-title" className="sr-only">
          {t.captureTitleLabel}
        </FieldLabel>
        <Input
          id="capture-title"
          name="title"
          autoFocus
          required
          maxLength={120}
          autoComplete="off"
          placeholder={t.captureTitlePlaceholder}
          aria-invalid={titleError || undefined}
          className="h-12 border-0 px-2 text-xl shadow-none md:text-xl"
        />
        {titleError && <FieldError>{t.fieldError.title}</FieldError>}
      </Field>
      {showPitch && (
        <Field>
          <FieldLabel htmlFor="capture-pitch">{t.capturePitchLabel}</FieldLabel>
          <Textarea id="capture-pitch" name="pitch" rows={2} placeholder={t.capturePitchPlaceholder} />
        </Field>
      )}
      <div className="flex flex-wrap items-center gap-3">
        <span className="text-sm text-muted-foreground">{t.importanceLegend}</span>
        <ImportancePicker name="importance" value={importance} onChange={setImportance} />
        {!showPitch && (
          <Button type="button" variant="ghost" size="sm" onClick={() => setShowPitch(true)}>
            {t.captureAddPitch}
          </Button>
        )}
        <Button type="submit" size="sm" disabled={pending} className="ml-auto">
          {t.captureSubmit}
        </Button>
      </div>
    </form>
  );
}
