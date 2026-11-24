# Founder OS Dilim 1 (İskelet ve Fikir Kapısı) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Çalışan bir yerel uygulama: fikir yakalanır, K1/K3/K4/K5 kuralları zorlanır, fikir araştırmaya alınır ve elle karara bağlanır; her değişiklik olay kaydına düşer.

**Architecture:** Saf domain fonksiyonları (`src/domain`) kuralları hesaplar; servis katmanı (`src/services`) kullanıcı kimliğiyle çağrılır, durumu ve olayı tek transaction'da yazar; Next.js sayfası ve server action'lar yalnızca servisi çağırır. Veri SQLite dosyasındadır, şema Drizzle ile tanımlıdır.

**Tech Stack:** Next.js 16.4 (App Router), React 19.3, TypeScript 5.9 strict, Tailwind 4.3, shadcn/ui, Drizzle ORM 0.45, drizzle-kit 0.31, better-sqlite3 13.2, Zod 4.6, Vitest 5.1.

**Spec:** `docs/superpowers/specs/2026-11-24-founder-os-design.md`. Bu plan tasarımın 12. bölümündeki dört dilimin ilkidir. Dilim 2-4 ayrı planlardır.

## Global Constraints

- Node 22 ya da üstü, Windows'ta çalışır; yalnızca localhost; giriş yok; ücretli API çağrısı yok.
- `@types/node` `^22` olmalı (Vitest 5.1 `^20` ile kurulmuyor).
- `next/font/google` kullanılmaz; derleme ağ erişimi olmadan geçmelidir.
- `src/domain/**` saftır: yalnızca `zod` içe aktarır; veritabanı, Next.js ve saat (`new Date()`) bilmez, zamanı parametre alır.
- Veritabanına yalnızca `src/services/**` erişir, o da `src/db/**` üzerinden. Her servis `userId` alır. Yerel kullanıcının kimliği `local`.
- Sınırların tek kaynağı `LIMITS`: 1 araştırma, 2 aktif proje, 24 saat bekleme, 7 gün kanıtsızlık.
- Arayüz Türkçedir ve bütün metinler `src/ui/messages.tr.ts` içindedir.
- Her durum değişikliği ile olay kaydı aynı transaction'dadır. `events` tablosu güncellenemez ve silinemez.
- Bu dilimde ajan ya da AI kod yolu yoktur.
- Veritabanı dosyası `data/` altındadır ve repoya girmez.
- Her görev `npm run typecheck && npm test` yeşilken commit ile biter.

## Yürütme ortamı

Plan, İlyas'ın makinesinde yerel bir Claude Code oturumunda uygulanır. Bütün komutlar repo kökünde (`domain.ts` dosyasının bulunduğu klasör) çalışır. Repo henüz bir git deposu değildir; Görev 1 `git init` ile başlar. Başlamadan önce `node -v` 22 ya da üstünü göstermelidir.

## Review Focus

1. **Boş ya da aşırı uzun başlık** (yalnız boşluk, 121+ karakter): kayıt oluşmaz, alan hatası görünür. Test: Görev 3 (CHECK), Görev 4 (`capture`).
2. **Bayat sekme:** başka sekmede durumu değişmiş fikre işlem yapılırsa sessiz üzerine yazma olmaz, "yenile" mesajı çıkar. Test: Görev 4 (`InvalidTransitionError`), Görev 5 (action eşlemesi).
3. **Art arda iki "Araştırmaya al":** iki farklı fikir için peş peşe çağrıda ikincisi K1'e takılır. Test: Görev 4.
4. **Yalnız boşluktan oluşan istisna gerekçesi** istisna sayılmaz. Test: Görev 2, Görev 4.
5. **İlk çalıştırma:** veritabanı dosyası ve klasörü yokken uygulama kendisi oluşturur, migration uygular, yerel kullanıcıyı ekler; ikinci açılışta kopya kullanıcı oluşmaz. Test: Görev 3.

---

### Task 1: İskelet ve mevcut dosyaların yerleşimi

**Files:**
- Create: `package.json`, `next.config.ts`, `tsconfig.json`, `eslint.config.mjs`, `src/app/*` (create-next-app çıktısı), `vitest.config.ts`, `.env.example`, `README.md`
- Move: `domain.ts` → `src/domain/plan.ts`; `domain.test.ts` → `src/domain/plan.test.ts`; `schema.sql` → `docs/reference/schema.postgres.sql`; `schema.test.mjs` → `docs/reference/schema.postgres.test.mjs`; inceleme PDF'i → `docs/reference/`
- Modify: `AGENTS.md` (Next.js bloğunun altına proje haritası), `.gitignore`, `src/app/layout.tsx`, `src/app/globals.css`

**Interfaces:**
- Produces: npm betikleri `dev`, `build`, `lint`, `test` (`vitest run`), `typecheck` (`tsc --noEmit`). `src/domain/plan.ts` dışa aktarımları değişmez: `PHASES`, `Step`, `Dep`, `NextAction`, `isReady`, `nextAction`, `canComplete`, `PlanPatch`, `validatePatch`.

- [ ] **Step 1: İskeleti geçici klasörde üret ve repo köküne taşı**

```bash
npx create-next-app@16.4.6 fos-tmp --ts --tailwind --eslint --app --src-dir --use-npm --import-alias "@/*" --yes
```

`fos-tmp` içeriği (`.git` ve `node_modules` hariç) repo köküne kopyalanır, sonra `fos-tmp` silinir. Mevcut `.claude/`, `.agents/`, `docs/` ve `skills-lock.json` yerinde kalır. Repo kökünde `git init` çalıştırılır.

- [ ] **Step 2: Bağımlılıkları kur**

```bash
npm i -D @types/node@^22 vitest@^5 drizzle-kit@^0.31 @types/better-sqlite3
npm i zod@^4 drizzle-orm@^0.45 better-sqlite3@^13
```

- [ ] **Step 3: Google yazı tipini kaldır**

`src/app/layout.tsx`: `next/font/google` içe aktarımı ve `geist*` değişkenleri silinir; `<html lang="tr">`; `metadata.title = "Founder OS"`. `src/app/globals.css`: gövde yazı tipi `ui-sans-serif, system-ui, "Segoe UI", sans-serif`.

- [ ] **Step 4: Mevcut dosyaları taşı ve testleri Vitest'e bağla**

`domain.ts` içeriği değişmeden `src/domain/plan.ts` olur. `plan.test.ts` içinde yalnızca üç değişiklik yapılır: içe aktarma yolu `./plan`; özel `t` koşucusu `import { test as t } from 'vitest'` ile değişir; sondaki `console.log` satırı silinir. Test adları ve doğrulamalar aynen kalır.

`vitest.config.ts`: `environment: 'node'`, `include: ['src/**/*.test.ts']`, `@` takma adı `./src`.

- [ ] **Step 5: Mevcut 18 testin geçtiğini doğrula**

Run: `npx vitest run src/domain/plan.test.ts`
Expected: `Tests  18 passed (18)`

- [ ] **Step 6: `AGENTS.md` proje haritasını yaz**

Next.js'in yönettiği bloğa dokunulmaz. Altına en fazla 60 satırlık şu başlıklar eklenir: **Ne** (iki cümle), **Komutlar** (beş betik), **Klasörler** (`src/domain`, `src/db`, `src/services`, `src/app`, `src/ui`, `docs`), **Kurallar** (Global Constraints'teki maddeler), **Kapsam dışı** (tasarım 3. bölüm), **Dokümanlar** (tasarım, plan, rakip takibi yolları).

- [ ] **Step 7: `.env.example`, `.gitignore`, `README.md`**

`.env.example`: `FOUNDER_OS_DB=./data/founder-os.db`. `.gitignore`'a `data/` eklenir. `README.md`: kurulum (`npm install`, `npm run dev`), test, veritabanı konumu.

- [ ] **Step 8: Doğrula**

Run: `npm run typecheck && npm test && npm run build`
Expected: tip hatası yok; 18 test geçer; derleme ağ erişimi olmadan tamamlanır.

- [ ] **Step 9: Commit**

```bash
git add -A
git commit -m "chore: init Next.js 16 + Tailwind + Vitest, place existing domain files"
```

---

### Task 2: Fikir kuralları (saf domain)

**Files:**
- Create: `src/domain/ideas.ts`
- Test: `src/domain/ideas.test.ts`

**Interfaces:**
- Produces:

```ts
export const LIMITS = { maxResearching: 1, maxActiveProjects: 2, cooldownHours: 24, staleDays: 7 } as const;

export type IdeaStatus = 'pool' | 'researching' | 'go' | 'no_go' | 'parked';
export type Verdict = 'go' | 'no_go' | 'parked';
export type IdeaAction = 'start_research' | 'decide_go' | 'decide_no_go' | 'decide_park' | 'reopen';

export interface IdeaFact { id: string; status: IdeaStatus; pooledAt: Date }
export interface ActiveProjectFact { id: string; activatedAt: Date; lastEvidencedCloseAt: Date | null }

export type Violation =
  | { rule: 'K1'; researchingIdeaId: string }
  | { rule: 'K2'; activeCount: number }
  | { rule: 'K3' }
  | { rule: 'K4'; hoursLeft: number }
  | { rule: 'K5'; projectId: string; daysSinceEvidence: number | null };

export type Gate = { ok: true; overridden: Violation[] } | { ok: false; violations: Violation[] };

export function canStartResearch(idea: IdeaFact, ideas: IdeaFact[], activeProjects: ActiveProjectFact[], now: Date, overrideReason?: string): Gate;
export function canDecideGo(hasAcceptedBrief: boolean, overrideReason?: string): Gate;
export function canActivateProject(activeProjects: ActiveProjectFact[], overrideReason?: string): Gate;
export function nextIdeaStatus(status: IdeaStatus, action: IdeaAction): IdeaStatus | null;
```

- [ ] **Step 1: Başarısız testleri yaz**

```ts
import { describe, expect, test } from 'vitest';
import { canActivateProject, canDecideGo, canStartResearch, nextIdeaStatus, type ActiveProjectFact, type IdeaFact } from './ideas';

const H = 3_600_000, D = 24 * H;
const now = new Date('2026-12-01T12:00:00Z');
const ago = (ms: number) => new Date(now.getTime() - ms);
const idea = (id: string, over: Partial<IdeaFact> = {}): IdeaFact => ({ id, status: 'pool', pooledAt: ago(2 * D), ...over });
const project = (over: Partial<ActiveProjectFact> = {}): ActiveProjectFact => ({ id: 'p1', activatedAt: ago(8 * D), lastEvidencedCloseAt: ago(1 * D), ...over });

describe('canStartResearch', () => {
  test('kural ihlali yoksa geçer', () => {
    expect(canStartResearch(idea('a'), [idea('a')], [project()], now)).toEqual({ ok: true, overridden: [] });
  });
  test('K1: başka fikir araştırmada', () => {
    const r = canStartResearch(idea('a'), [idea('a'), idea('b', { status: 'researching' })], [], now);
    expect(r).toEqual({ ok: false, violations: [{ rule: 'K1', researchingIdeaId: 'b' }] });
  });
  test('K4: 23 saat önce havuza girdi, 1 saat kaldı', () => {
    expect(canStartResearch(idea('a', { pooledAt: ago(23 * H) }), [], [], now)).toEqual({ ok: false, violations: [{ rule: 'K4', hoursLeft: 1 }] });
  });
  test('K4: tam 24 saatte geçer', () => {
    expect(canStartResearch(idea('a', { pooledAt: ago(24 * H) }), [], [], now).ok).toBe(true);
  });
  test.each([
    ['8 günlük proje, son kanıt 8 gün önce', { lastEvidencedCloseAt: ago(8 * D) }, [{ rule: 'K5', projectId: 'p1', daysSinceEvidence: 8 }]],
    ['8 günlük proje, hiç kanıt yok', { lastEvidencedCloseAt: null }, [{ rule: 'K5', projectId: 'p1', daysSinceEvidence: null }]],
    ['8 günlük proje, son kanıt 6 gün önce', { lastEvidencedCloseAt: ago(6 * D) }, []],
    ['6 günlük proje, hiç kanıt yok', { activatedAt: ago(6 * D), lastEvidencedCloseAt: null }, []],
  ])('K5: %s', (_n, over, expected) => {
    const r = canStartResearch(idea('a'), [], [project(over)], now);
    expect(r.ok ? [] : r.violations).toEqual(expected);
  });
  test('ihlaller kural sırasıyla birlikte döner', () => {
    const r = canStartResearch(idea('a', { pooledAt: ago(1 * H) }), [idea('b', { status: 'researching' })], [project({ lastEvidencedCloseAt: null })], now);
    expect(r.ok ? [] : r.violations.map((v) => v.rule)).toEqual(['K1', 'K4', 'K5']);
  });
  test('gerekçe ihlali istisnaya çevirir; yalnız boşluk çevirmez', () => {
    const args = [idea('a', { pooledAt: ago(1 * H) }), [], [], now] as const;
    expect(canStartResearch(...args, '   ').ok).toBe(false);
    expect(canStartResearch(...args, 'Rakip dün çıktı, beklenemez')).toEqual({ ok: true, overridden: [{ rule: 'K4', hoursLeft: 23 }] });
  });
});

test('canDecideGo: dosya yoksa K3, gerekçeyle aşılır', () => {
  expect(canDecideGo(true)).toEqual({ ok: true, overridden: [] });
  expect(canDecideGo(false)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  expect(canDecideGo(false, 'Araştırma skill\'i henüz yok')).toEqual({ ok: true, overridden: [{ rule: 'K3' }] });
});

test('canActivateProject: iki aktif projede K2', () => {
  expect(canActivateProject([project()]).ok).toBe(true);
  expect(canActivateProject([project(), project({ id: 'p2' })])).toEqual({ ok: false, violations: [{ rule: 'K2', activeCount: 2 }] });
});

test.each([
  ['pool', 'start_research', 'researching'], ['pool', 'decide_no_go', 'no_go'], ['pool', 'decide_park', 'parked'],
  ['pool', 'decide_go', null], ['pool', 'reopen', null],
  ['researching', 'decide_go', 'go'], ['researching', 'decide_no_go', 'no_go'], ['researching', 'decide_park', 'parked'],
  ['researching', 'start_research', null],
  ['no_go', 'reopen', 'pool'], ['parked', 'reopen', 'pool'],
  ['go', 'reopen', null], ['go', 'start_research', null],
] as const)('geçiş: %s + %s -> %s', (status, action, expected) => {
  expect(nextIdeaStatus(status, action)).toBe(expected);
});
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

Run: `npx vitest run src/domain/ideas.test.ts`
Expected: FAIL, `./ideas` bulunamadı.

- [ ] **Step 3: `src/domain/ideas.ts` dosyasını yaz**

Değerler: K4 ihlali `now - pooledAt < 24 saat` iken; `hoursLeft` kalan sürenin yukarı yuvarlanmış saati. K5 yalnızca `now - activatedAt > 7 gün` olan projelere uygulanır; ihlal `lastEvidencedCloseAt` boşsa ya da `now - lastEvidencedCloseAt > 7 gün` ise; `daysSinceEvidence` aşağı yuvarlanmış gün. K1 aday fikrin kendisini saymaz. İhlaller K1, K4, K5 sırasıyla döner. İstisna yalnızca `overrideReason?.trim()` doluysa geçerlidir.

- [ ] **Step 4: Testlerin geçtiğini doğrula**

Run: `npx vitest run src/domain/ideas.test.ts`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add src/domain/ideas.ts src/domain/ideas.test.ts
git commit -m "feat(domain): idea gate rules K1-K5 and idea status transitions"
```

---

### Task 3: Şema ve veritabanı istemcisi

**Files:**
- Create: `src/db/schema.ts`, `src/db/client.ts`, `drizzle.config.ts`, `drizzle/0000_*.sql` (üretilir), `drizzle/0001_events_append_only.sql` (elle)
- Test: `src/db/schema.test.ts`
- Modify: `package.json` (`"db:generate": "drizzle-kit generate"`)

**Interfaces:**
- Produces:

```ts
// src/db/schema.ts: users, ideas, decisions, events tabloları
// src/db/client.ts
export type Db = BetterSQLite3Database<typeof schema>;
export const LOCAL_USER_ID = 'local';
export function openDb(file: string): Db; // ':memory:' kabul eder; klasörü oluşturur; foreign_keys=ON, WAL; migration uygular; yerel kullanıcıyı ekler
export function getDb(): Db;              // process.env.FOUNDER_OS_DB ?? './data/founder-os.db'; süreç başına tek örnek
```

Sütunlar (zamanlar milisaniye tamsayı, `timestamp_ms`). Tabloda veritabanı adları yazılıdır; TypeScript alan adları camelCase'dir (`owner_id` → `ownerId`, `superseded_by` → `supersededBy`):

| Tablo | Sütunlar ve kısıtlar |
|---|---|
| `users` | `id` PK; `name`; `created_at` |
| `ideas` | `id` PK; `owner_id` → `users.id`; `title` (kırpılmış uzunluk 1-120); `pitch` varsayılan `''`; `importance` 1-3; `status` varsayılan `'pool'`, beş değerden biri; `revisit_at` boş olabilir; `project_id` boş olabilir; `created_at`; `pooled_at`; `research_started_at` boş olabilir; `decided_at` boş olabilir. CHECK: `(status in ('go','no_go','parked')) = (decided_at is not null)`; `status <> 'researching' or research_started_at is not null`. İndeks `(owner_id, status)` |
| `decisions` | `id` PK; `owner_id` → `users.id`; `idea_id` → `ideas.id`, boş olabilir; `project_id` boş olabilir; `category` (`idea`, `product`, `scope`, `tech`, `tool`, `pricing`, `other`); `question`; `choice`; `rationale` (kırpılmış uzunluk > 0); `alternatives` JSON metni, varsayılan `'[]'`; `status` (`accepted`, `superseded`), varsayılan `accepted`; `superseded_by` → `decisions.id`, boş olabilir; `decided_at`. CHECK: `(status = 'superseded') = (superseded_by is not null)`; `idea_id is not null or project_id is not null`. İndeks `(owner_id, idea_id)` |
| `events` | `id` otomatik artan PK; `owner_id` → `users.id`; `idea_id`, `project_id` boş olabilir; `actor` (`user`, `system`, `agent`); `type`; `payload` JSON metni, varsayılan `'{}'`; `created_at`. İndeks `(owner_id, created_at)`. Tetikleyiciler: UPDATE ve DELETE `RAISE(ABORT, 'events are append-only')` |

- [ ] **Step 1: Başarısız testleri yaz**

```ts
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { sql } from 'drizzle-orm';
import { expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb } from './client';
import { decisions, events, ideas, users } from './schema';

const t0 = new Date('2026-12-01T12:00:00Z');
const idea = (over: Partial<typeof ideas.$inferInsert> = {}) =>
  ({ id: crypto.randomUUID(), ownerId: LOCAL_USER_ID, title: 'Fikir', importance: 2, createdAt: t0, pooledAt: t0, ...over });

test('ilk açılış: iç içe klasörü oluşturur, yerel kullanıcıyı bir kez ekler', () => {
  const file = join(mkdtempSync(join(tmpdir(), 'fos-')), 'a', 'b', 'founder-os.db');
  openDb(file);
  const db = openDb(file);
  expect(db.select().from(users).all().map((u) => u.id)).toEqual([LOCAL_USER_ID]);
});

test.each([
  ['önem 4', { importance: 4 }, /CHECK/],
  ['yalnız boşluk başlık', { title: '   ' }, /CHECK/],
  ['121 karakter başlık', { title: 'a'.repeat(121) }, /CHECK/],
  ['karar tarihi olmadan go', { status: 'go' }, /CHECK/],
  ['başlangıç tarihi olmadan araştırma', { status: 'researching' }, /CHECK/],
  ['bilinmeyen sahip', { ownerId: 'yok' }, /FOREIGN KEY/],
])('ideas reddeder: %s', (_n, over, error) => {
  const db = openDb(':memory:');
  expect(() => db.insert(ideas).values(idea(over as never)).run()).toThrow(error);
});

test('decisions: hedefsiz, boş gerekçeli ve halefsiz "superseded" kayıt reddedilir', () => {
  const db = openDb(':memory:');
  const i = idea(); db.insert(ideas).values(i).run();
  const d = (over: object = {}) => ({ id: crypto.randomUUID(), ownerId: LOCAL_USER_ID, ideaId: i.id, category: 'idea', question: 'q', choice: 'go', rationale: 'r', decidedAt: t0, ...over });
  expect(() => db.insert(decisions).values(d({ ideaId: null })).run()).toThrow(/CHECK/);
  expect(() => db.insert(decisions).values(d({ rationale: '  ' })).run()).toThrow(/CHECK/);
  expect(() => db.insert(decisions).values(d({ status: 'superseded' })).run()).toThrow(/CHECK/);
  db.insert(decisions).values(d()).run();
});

test('events yalnız eklenir', () => {
  const db = openDb(':memory:');
  db.insert(events).values({ ownerId: LOCAL_USER_ID, actor: 'user', type: 'idea.captured', createdAt: t0 }).run();
  expect(() => db.run(sql`update events set type = 'x'`)).toThrow(/append-only/);
  expect(() => db.run(sql`delete from events`)).toThrow(/append-only/);
});
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

Run: `npx vitest run src/db/schema.test.ts`
Expected: FAIL, `./client` bulunamadı.

- [ ] **Step 3: `src/db/schema.ts` ve `drizzle.config.ts` yaz, migration üret**

`drizzle.config.ts`: `dialect: 'sqlite'`, `schema: './src/db/schema.ts'`, `out: './drizzle'`. CHECK kısıtları tablo tanımında `check()` ile yazılır.

Run: `npm run db:generate`
Expected: `drizzle/0000_*.sql` oluşur ve `CONSTRAINT ... CHECK` satırlarını içerir.

- [ ] **Step 4: Tetikleyici migration'ını ekle**

Run: `npx drizzle-kit generate --custom --name events_append_only`

Üretilen boş dosyaya `events_no_update` ve `events_no_delete` tetikleyicileri yazılır; ikisi de `RAISE(ABORT, 'events are append-only')` çağırır.

- [ ] **Step 5: `src/db/client.ts` yaz**

`openDb`: dosya yolu `':memory:'` değilse üst klasörü `mkdirSync(..., { recursive: true })` ile oluşturur; `foreign_keys = ON` ve `journal_mode = WAL` ayarlar; `drizzle-orm/better-sqlite3/migrator` ile `./drizzle` klasörünü uygular; `local` kullanıcısını `onConflictDoNothing` ile ekler.

- [ ] **Step 6: Testlerin geçtiğini doğrula**

Run: `npx vitest run src/db/schema.test.ts`
Expected: PASS

- [ ] **Step 7: Commit**

```bash
git add src/db drizzle drizzle.config.ts package.json
git commit -m "feat(db): SQLite schema for users, ideas, decisions, events with constraints"
```

---

### Task 4: Fikir servisi

**Files:**
- Create: `src/services/ideas.ts`
- Test: `src/services/ideas.test.ts`

**Interfaces:**
- Consumes: `Db`, `LOCAL_USER_ID`, `openDb` (Görev 3); `canStartResearch`, `canDecideGo`, `nextIdeaStatus`, `Violation`, `Verdict`, `IdeaStatus`, `IdeaAction` (Görev 2).
- Produces:

```ts
export class NotFoundError extends Error {}
export class InvalidTransitionError extends Error { constructor(readonly ideaId: string, readonly status: IdeaStatus, readonly action: IdeaAction) }
export class ValidationError extends Error { constructor(readonly field: 'title' | 'rationale' | 'rejectedAlternative' | 'reason') }

export type IdeaRow = typeof ideas.$inferSelect;
export type GateResult = { ok: true; idea: IdeaRow; overridden: Violation[] } | { ok: false; violations: Violation[] };

export function ideaService(db: Db, userId: string, now?: () => Date): {
  capture(input: { title: string; pitch?: string; importance: 1 | 2 | 3 }): IdeaRow;
  list(): { researching: IdeaRow[]; pool: IdeaRow[]; decided: IdeaRow[] };
  setImportance(ideaId: string, importance: 1 | 2 | 3): IdeaRow;
  startResearch(ideaId: string, overrideReason?: string): GateResult;
  decide(ideaId: string, input: { verdict: Verdict; rationale: string; rejectedAlternative?: string; revisitAt?: Date; overrideReason?: string }): GateResult;
  reopen(ideaId: string, reason: string): IdeaRow;
};
```

Davranış kararları:

- `capture`: başlık kırpılır; 1-120 karakter dışındaysa `ValidationError('title')`. `createdAt = pooledAt = now()`. Olay: `idea.captured`.
- `list`: yalnızca `userId` satırları. Havuz önem azalan, sonra `pooledAt` artan. Karara bağlananlar `decidedAt` azalan.
- `startResearch`: başka kullanıcının ya da olmayan fikir `NotFoundError`. `nextIdeaStatus` boş dönerse `InvalidTransitionError`. Aktif proje listesi bu dilimde boştur (servis içindeki tek özel fonksiyon `activeProjectFacts()` boş dizi döner; Dilim 3 doldurur). Geçerse `status = 'researching'`, `researchStartedAt = now()`, olay `research.started`. Aşılan her kural için ayrı `limit.overridden` olayı: `payload = { rule, reason }`.
- `decide`: `rationale` kırpılmış boşsa `ValidationError('rationale')`. `go` için `rejectedAlternative` zorunlu, yoksa `ValidationError('rejectedAlternative')`. `go` yalnızca `researching` durumundan verilir ve `canDecideGo(hasAcceptedBrief(), overrideReason)` kapısından geçer; `hasAcceptedBrief()` bu dilimde `false` döner (Dilim 2 doldurur). Karar satırı: `category = 'idea'`, `question = 'Bu fikir yapılmalı mı?'`, `choice = verdict`, `alternatives = rejectedAlternative ? [{ name: rejectedAlternative }] : []`. Fikrin önceki `accepted` kararı varsa `superseded` olur ve `superseded_by` yeni kararı gösterir. `revisitAt` yalnızca `parked` için yazılır. Olay: `idea.decided`, `payload = { verdict, decisionId }`.
- `reopen`: `reason` kırpılmış boşsa `ValidationError('reason')`. `status = 'pool'`, `pooledAt = now()`, `decidedAt = revisitAt = null`. Olay: `idea.reopened`, `payload = { reason }`.
- Her değişiklik ve olayları tek `db.transaction` içindedir. Önce ana olay, ardından `limit.overridden` olayları yazılır. Olayların `actor` değeri `user`.

- [ ] **Step 1: Başarısız testleri yaz**

```ts
import { eq } from 'drizzle-orm';
import { beforeEach, expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb, type Db } from '@/db/client';
import { decisions, events, ideas, users } from '@/db/schema';
import { ideaService, InvalidTransitionError, NotFoundError, ValidationError } from './ideas';

const H = 3_600_000;
let db: Db; let clock: Date; let svc: ReturnType<typeof ideaService>;
const advance = (ms: number) => { clock = new Date(clock.getTime() + ms); };
const types = () => db.select().from(events).all().map((e) => e.type);

beforeEach(() => {
  db = openDb(':memory:'); clock = new Date('2026-12-01T12:00:00Z');
  svc = ideaService(db, LOCAL_USER_ID, () => clock);
});

test('capture: başlığı kırpar, olay yazar; geçersiz başlıkta satır oluşmaz', () => {
  expect(svc.capture({ title: '  Fatura hatırlatıcı  ', importance: 3 }).title).toBe('Fatura hatırlatıcı');
  expect(types()).toEqual(['idea.captured']);
  expect(() => svc.capture({ title: '   ', importance: 2 })).toThrow(ValidationError);
  expect(() => svc.capture({ title: 'a'.repeat(121), importance: 2 })).toThrow(ValidationError);
  expect(db.select().from(ideas).all()).toHaveLength(1);
});

test('list: havuz önem azalan, sonra eski olan önce', () => {
  svc.capture({ title: 'düşük', importance: 1 }); advance(H);
  svc.capture({ title: 'yüksek-eski', importance: 3 }); advance(H);
  svc.capture({ title: 'yüksek-yeni', importance: 3 });
  expect(svc.list().pool.map((i) => i.title)).toEqual(['yüksek-eski', 'yüksek-yeni', 'düşük']);
});

test('K4: 24 saat dolmadan araştırma başlamaz, dolunca başlar', () => {
  const a = svc.capture({ title: 'a', importance: 2 });
  expect(svc.startResearch(a.id)).toEqual({ ok: false, violations: [{ rule: 'K4', hoursLeft: 24 }] });
  advance(24 * H);
  const r = svc.startResearch(a.id);
  expect(r.ok && r.idea.status).toBe('researching');
  expect(types()).toEqual(['idea.captured', 'research.started']);
});

test('K1: art arda iki başlatmada ikincisi takılır; gerekçeyle aşılır ve kayda geçer', () => {
  const a = svc.capture({ title: 'a', importance: 2 }); const b = svc.capture({ title: 'b', importance: 2 });
  advance(24 * H); svc.startResearch(a.id);
  expect(svc.startResearch(b.id)).toEqual({ ok: false, violations: [{ rule: 'K1', researchingIdeaId: a.id }] });
  expect(svc.startResearch(b.id, '   ').ok).toBe(false);
  const r = svc.startResearch(b.id, 'İkisi aynı pazarda, birlikte bakılmalı');
  expect(r.ok && r.overridden).toEqual([{ rule: 'K1', researchingIdeaId: a.id }]);
  const ov = db.select().from(events).where(eq(events.type, 'limit.overridden')).all();
  expect(ov.map((e) => JSON.parse(e.payload))).toEqual([{ rule: 'K1', reason: 'İkisi aynı pazarda, birlikte bakılmalı' }]);
});

test('bayat sekme: zaten araştırmadaki fikir yeniden başlatılamaz', () => {
  const a = svc.capture({ title: 'a', importance: 2 }); advance(24 * H); svc.startResearch(a.id);
  expect(() => svc.startResearch(a.id)).toThrow(InvalidTransitionError);
});

test('decide go: dosya yoksa K3; gerekçeyle geçer; karar ve olay yazılır', () => {
  const a = svc.capture({ title: 'a', importance: 2 }); advance(24 * H); svc.startResearch(a.id);
  const input = { verdict: 'go' as const, rationale: 'Üç rakip de mobil değil', rejectedAlternative: 'Önce web sürümü' };
  expect(() => svc.decide(a.id, { ...input, rationale: ' ' })).toThrow(ValidationError);
  expect(() => svc.decide(a.id, { ...input, rejectedAlternative: undefined })).toThrow(ValidationError);
  expect(svc.decide(a.id, input)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  const r = svc.decide(a.id, { ...input, overrideReason: 'Araştırma skill\'i Dilim 2\'de geliyor' });
  expect(r.ok && r.idea.status).toBe('go');
  const d = db.select().from(decisions).all();
  expect(d).toHaveLength(1);
  expect(d[0]).toMatchObject({ category: 'idea', choice: 'go', status: 'accepted', alternatives: JSON.stringify([{ name: 'Önce web sürümü' }]) });
  expect(types().slice(-2)).toEqual(['idea.decided', 'limit.overridden']);
});

test('park, yeniden aç: bekleme süresi yeniden başlar; yeni karar eskisinin yerini alır', () => {
  const a = svc.capture({ title: 'a', importance: 2 });
  const revisitAt = new Date('2027-01-12T00:00:00Z');
  svc.decide(a.id, { verdict: 'parked', rationale: 'Önce eldeki proje', revisitAt });
  expect(svc.list().decided[0]).toMatchObject({ status: 'parked', revisitAt });
  expect(() => svc.reopen(a.id, ' ')).toThrow(ValidationError);
  advance(48 * H);
  expect(svc.reopen(a.id, 'Eldeki proje bitti')).toMatchObject({ status: 'pool', pooledAt: clock, decidedAt: null, revisitAt: null });
  expect(svc.startResearch(a.id)).toEqual({ ok: false, violations: [{ rule: 'K4', hoursLeft: 24 }] });
  svc.decide(a.id, { verdict: 'no_go', rationale: 'Pazar küçük' });
  const [oldD, newD] = db.select().from(decisions).orderBy(decisions.decidedAt).all();
  expect(oldD).toMatchObject({ status: 'superseded', supersededBy: newD.id });
});

test('sahiplik: başka kullanıcı yerel kullanıcının fikrini göremez ve değiştiremez', () => {
  const a = svc.capture({ title: 'a', importance: 2 });
  db.insert(users).values({ id: 'other', name: 'Other', createdAt: clock }).run();
  const other = ideaService(db, 'other', () => clock);
  expect(other.list()).toEqual({ researching: [], pool: [], decided: [] });
  expect(() => other.startResearch(a.id)).toThrow(NotFoundError);
});
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

Run: `npx vitest run src/services/ideas.test.ts`
Expected: FAIL, `./ideas` bulunamadı.

- [ ] **Step 3: `src/services/ideas.ts` dosyasını yaz**

Yukarıdaki davranış kararlarına göre. `IdeaRow` satırları domain'e `{ id, status, pooledAt }` olarak verilir.

- [ ] **Step 4: Testlerin geçtiğini doğrula**

Run: `npm run typecheck && npm test`
Expected: bütün testler geçer.

- [ ] **Step 5: Commit**

```bash
git add src/services
git commit -m "feat(ideas): idea service with gates, overrides, decisions and event log"
```

---

### Task 5: Fikirler ekranı

**Files:**
- Create: `src/ui/messages.tr.ts`, `src/app/fikirler/page.tsx`, `src/app/fikirler/actions.ts`, `src/app/fikirler/capture-form.tsx`, `src/app/fikirler/idea-row.tsx`, `src/app/fikirler/decision-form.tsx`, `components.json`, `src/components/ui/*` (shadcn üretir)
- Test: `src/ui/messages.test.ts`
- Modify: `src/app/page.tsx` (`/fikirler`'e yönlendirir), `src/app/layout.tsx` (üst çubuk: "Founder OS", "Fikirler")

**Interfaces:**
- Consumes: `ideaService`, hata sınıfları, `IdeaRow` (Görev 4); `getDb`, `LOCAL_USER_ID` (Görev 3); `Violation`, `LIMITS` (Görev 2).
- Produces:

```ts
// src/ui/messages.tr.ts
export function violationText(v: Violation): string;
export const t: { staleIdea: string; overrideLabel: string; captureTitlePlaceholder: string; /* ekranın diğer sabit metinleri */ };

// src/app/fikirler/actions.ts ('use server')
export type ActionState =
  | { ok: true }
  | { ok: false; violations?: Violation[]; fieldError?: 'title' | 'rationale' | 'rejectedAlternative' | 'reason'; stale?: true };
export async function captureIdeaAction(prev: ActionState | null, form: FormData): Promise<ActionState>;
export async function startResearchAction(prev: ActionState | null, form: FormData): Promise<ActionState>;
export async function decideIdeaAction(prev: ActionState | null, form: FormData): Promise<ActionState>;
export async function reopenIdeaAction(prev: ActionState | null, form: FormData): Promise<ActionState>;
```

- [ ] **Step 1: shadcn bileşenlerini kur**

```bash
npx shadcn@latest init -d
npx shadcn@latest add button input textarea badge label dialog radio-group
```

`init` Google yazı tipi eklediyse Görev 1 Step 3'teki gibi kaldırılır.

- [ ] **Step 2: Mesaj testini yaz**

```ts
import { expect, test } from 'vitest';
import { violationText } from './messages.tr';

test('kural metinleri', () => {
  expect(violationText({ rule: 'K1', researchingIdeaId: 'x' })).toBe('Araştırmada zaten bir fikir var. Önce onu karara bağla.');
  expect(violationText({ rule: 'K2', activeCount: 2 })).toBe('İki aktif proje var. Yeni proje için birini duraklat.');
  expect(violationText({ rule: 'K3' })).toBe('Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.');
  expect(violationText({ rule: 'K4', hoursLeft: 21 })).toBe('Bu fikir havuzda yeni. 21 saat sonra araştırmaya alınabilir.');
  expect(violationText({ rule: 'K5', projectId: 'p', daysSinceEvidence: 8 })).toBe('Aktif bir projede 8 gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.');
  expect(violationText({ rule: 'K5', projectId: 'p', daysSinceEvidence: null })).toBe('Aktif bir projede hiç kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.');
});
```

- [ ] **Step 3: Testin başarısız olduğunu doğrula, `messages.tr.ts` yaz, geçtiğini doğrula**

Run: `npx vitest run src/ui/messages.test.ts`
Expected: önce FAIL, dosya yazılınca PASS. `t.staleIdea = 'Bu fikir başka yerde değişti. Sayfayı yenile.'`, `t.overrideLabel = 'Gerekçeyle aş'`.

- [ ] **Step 4: Server action'ları yaz**

Her action `ideaService(getDb(), LOCAL_USER_ID)` çağırır. Eşleme: `GateResult.ok === false` → `{ ok: false, violations }`; `ValidationError` → `{ ok: false, fieldError }`; `InvalidTransitionError` ve `NotFoundError` → `{ ok: false, stale: true }`. Başarıda `/fikirler` yeniden doğrulanır.

- [ ] **Step 5: Sayfayı ve bileşenleri yaz**

Önce `node_modules/next/dist/docs/` içindeki Cache Components rehberi okunur: sayfa veritabanını istek anında okumalıdır, derleme anında değil.

Düzen tasarımın 9. bölümündeki taslaktır: üstte tek satırlık yakalama formu (başlık alanı odakta, önem üç noktalı seçim ve varsayılan 2, Enter gönderir, `pitch` isteğe bağlı ve kapalı); altında `ARAŞTIRMADA (n/1)`, `HAVUZ`, `KARARA BAĞLANAN`. Havuz satırında tek birincil eylem "Araştırmaya al"dır. Kural engelinde satırın altında `violationText` metinleri ve "Gerekçeyle aş" alanı açılır. Karar formu tek ekrandır: karar, gerekçe, (go için) reddedilen alternatif, (park için) yeniden bakma tarihi. Görsel yön için `frontend-design`, bileşen kullanımı için `shadcn` skill'i izlenir.

- [ ] **Step 6: Doğrula**

Run: `npm run typecheck && npm test && npm run build`
Expected: testler geçer; derleme çıktısında `/fikirler` statik olarak işaretli değildir.

- [ ] **Step 7: Tarayıcıda mutlu yol**

`npm run dev` ile: fikir eklenir ve havuzda "bekleme" notuyla görünür; "Araştırmaya al" K4 metnini gösterir; gerekçeyle aşılır ve fikir `ARAŞTIRMADA (1/1)` altına geçer; ikinci fikirde K1 metni çıkar; go kararı K3 gerekçesiyle verilir ve fikir `KARARA BAĞLANAN` altına düşer. Sayfa yenilenince durum korunur. Arayüz `web-design-guidelines` skill'iyle bir kez denetlenir.

- [ ] **Step 8: Commit**

```bash
git add -A
git commit -m "feat(ui): ideas screen with capture, research gate, override and decision"
```

---

## Dilim sonu

Bu dilim bittiğinde İlyas gerçek fikirlerini havuza atabilir. Go kararı Dilim 2'ye kadar yalnızca K3 istisnasıyla verilir; bu bilinçlidir ve her istisna kayda geçer. `instantiate`, `transition`, projeler, Bugün ekranı ve ajan arayüzü sonraki dilimlerin planlarındadır. Dilim 2 planından önce `docs/rakip-ve-ayrisma.md` gözden geçirilir.
