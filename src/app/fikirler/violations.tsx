'use client';

import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Field, FieldDescription, FieldLabel } from '@/components/ui/field';
import { Textarea } from '@/components/ui/textarea';
import type { Violation } from '@/domain/ideas';
import { t, violationText } from '@/ui/messages.tr';

/** Kural engelinin nedeni ve aynı yerde çıkış yolu. */
export function ViolationList({ violations }: { violations: Violation[] }) {
  return (
    <Alert>
      <AlertTitle>{t.blockedTitle}</AlertTitle>
      <AlertDescription>
        <ul className="flex flex-col gap-1">
          {violations.map((v) => (
            <li key={v.rule}>
              <span className="font-medium text-foreground">{v.rule}</span> {violationText(v)}
            </li>
          ))}
        </ul>
      </AlertDescription>
    </Alert>
  );
}

/** "Gerekçeyle aş" alanı; çevreleyen formun parçasıdır. */
export function OverrideField({ id }: { id: string }) {
  return (
    <Field>
      <FieldLabel htmlFor={id}>{t.overrideReasonLabel}</FieldLabel>
      <Textarea id={id} name="overrideReason" rows={2} required placeholder={t.overrideReasonPlaceholder} />
      <FieldDescription>{t.overrideHint}</FieldDescription>
    </Field>
  );
}

/** Engel paneli için gönder ve vazgeç düğmeleri. */
export function OverrideActions({ pending, onCancel }: { pending?: boolean; onCancel: () => void }) {
  return (
    <div className="flex gap-2">
      <Button type="submit" variant="outline" size="sm" disabled={pending}>
        {t.overrideLabel}
      </Button>
      <Button type="button" variant="ghost" size="sm" onClick={onCancel}>
        {t.cancel}
      </Button>
    </div>
  );
}
