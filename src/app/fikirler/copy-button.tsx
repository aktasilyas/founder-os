'use client';

import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { t } from '@/ui/messages.tr';

/** Pano API'si izin vermediğinde (iframe, eski tarayıcı) eski yol. */
function legacyCopy(text: string): boolean {
  const area = document.createElement('textarea');
  area.value = text;
  area.setAttribute('readonly', '');
  area.style.position = 'fixed';
  area.style.opacity = '0';
  document.body.appendChild(area);
  area.select();
  try {
    return document.execCommand('copy');
  } catch {
    return false;
  } finally {
    area.remove();
  }
}

/** Metni panoya kopyalar; pano erişilemezse metni seçilebilir biçimde gösterir. */
export function CopyButton({ text, label, variant = 'default' }: { text: string; label: string; variant?: 'default' | 'outline' }) {
  const [state, setState] = useState<'idle' | 'copied' | 'failed'>('idle');
  return (
    <div className="flex flex-col gap-2">
      <div className="flex items-center gap-3">
        <Button
          type="button"
          size="sm"
          variant={variant}
          onClick={async () => {
            try {
              await navigator.clipboard.writeText(text);
              setState('copied');
            } catch {
              setState(legacyCopy(text) ? 'copied' : 'failed');
            }
          }}
        >
          {label}
        </Button>
        <span role="status" className="text-sm text-muted-foreground">
          {state === 'copied' ? t.copied : ''}
        </span>
      </div>
      {state === 'failed' && (
        <p className="text-sm">
          {t.copyFailed} <code className="select-all rounded bg-muted px-1 py-0.5 break-all">{text}</code>
        </p>
      )}
    </div>
  );
}
