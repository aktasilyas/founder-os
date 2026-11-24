'use client';

import { ToggleGroup, ToggleGroupItem } from '@/components/ui/toggle-group';
import { cn } from '@/lib/utils';
import { importanceLabel } from '@/ui/messages.tr';

export type Importance = 1 | 2 | 3;

/** Üç noktalı önem göstergesi (salt okunur). */
export function ImportanceDots({ value, className }: { value: Importance; className?: string }) {
  return (
    <span role="img" aria-label={importanceLabel[value]} className={cn('inline-flex gap-1', className)}>
      {[1, 2, 3].map((n) => (
        <span key={n} className={cn('size-2 rounded-full', n <= value ? 'bg-primary' : 'bg-border')} />
      ))}
    </span>
  );
}

/** Önem seçimi: üç değerden biri, form için gizli alanla birlikte. */
export function ImportancePicker({ value, onChange, name }: { value: Importance; onChange: (v: Importance) => void; name: string }) {
  return (
    <>
      <input type="hidden" name={name} value={value} />
      <ToggleGroup
        aria-label={importanceLabel[value]}
        size="sm"
        spacing={0}
        value={[String(value)]}
        onValueChange={(vals) => {
          const v = Number(vals[0]);
          if (v === 1 || v === 2 || v === 3) onChange(v);
        }}
      >
        {([1, 2, 3] as const).map((n) => (
          <ToggleGroupItem key={n} value={String(n)} aria-label={importanceLabel[n]}>
            <ImportanceDots value={n} />
          </ToggleGroupItem>
        ))}
      </ToggleGroup>
    </>
  );
}
