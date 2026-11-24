# Founder OS Dilim 2 (Araştırma Kapısı) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Araştırmadaki bir fikir için ajan kaynaklı bir araştırma dosyası gönderir, İlyas dosyayı uygulamada inceleyip kabul ya da reddeder; go kararı artık kabul edilmiş dosyaya dayanır (K3 gerçek olur).

**Architecture:** Dosyanın şeması ve doğrulaması saf domain'dedir. Dosya `suggestions` tablosuna "öneri" olarak yazılır ve kabul edilene kadar hiçbir duruma dokunmaz. Ajan uygulamaya yalnızca komut satırı aracından (`fos`) ulaşır; araç servis katmanını doğrudan çağırır, sunucunun açık olması gerekmez.

**Tech Stack:** Dilim 1 ile aynı; ek olarak `tsx` (komut satırı aracını çalıştırmak için).

**Spec:** `docs/superpowers/specs/2026-11-24-founder-os-design.md` (özellikle 4., 7. ve 8. bölümler). Önceki plan: `docs/superpowers/plans/2026-11-24-dilim-1-fikir-kapisi.md`.

## Global Constraints

- Dilim 1 planındaki Global Constraints aynen geçerlidir.
- **K7:** ajan yalnızca öneri yazar. Komut satırı aracında karar verme, adım kapatma, fikri araştırmaya alma ve kural aşma komutu yoktur.
- Araştırma dosyası kabul edilene kadar fikrin durumunu, kararları ve K3'ü etkilemez.
- Ajan çıktısı arayüzde her zaman "AI önerisi" etiketiyle ve kullanıcının kendi girdisinden görsel olarak ayrı gösterilir.
- Karar formunda gerekçe alanı boş başlar; dosyadaki öneri kopyalanmaz.
- Kaynak linki yalnızca `http://` ya da `https://` ile başlar; başka şema şemada reddedilir ve arayüzde link olarak basılmaz.
- Araştırma dosyaları `data/research/` altında durur ve repoya girmez.
- Uygulama hiçbir LLM API'si çağırmaz; araştırmayı ajan kendi oturumunda yapar.

## Review Focus

1. **Bozuk ya da aşırı büyük dosya** (geçersiz JSON, 1 MB üstü): anlaşılır hata, çıkış kodu 1, kayıt yok. Test: Görev 3.
2. **Tehlikeli kaynak linki** (`javascript:`, `data:`): şemada reddedilir. Test: Görev 1.
3. **Araştırmada olmayan fikre dosya** (yanlış kimlik, havuzdaki ya da karara bağlanmış fikir, başka kullanıcının fikri): reddedilir. Test: Görev 2.
4. **İkinci gönderim:** yeni dosya bekleyen eskisini geçersiz kılar; aynı fikir için iki bekleyen dosya olmaz. Test: Görev 2.
5. **Yeniden açılan fikir:** önceki araştırma turunda kabul edilmiş dosya yeni turda K3'ü karşılamaz. Test: Görev 2.

---

### Task 0: Dilim 1 teslimini doğrula

Bu plan Dilim 1 planındaki arayüzlere göre yazıldı ve sonra `5eb0469` commit'iyle karşılaştırıldı: dosya adları ve imzalar uyuyor. Tek fark: Dilim 1 servis metotlarına isteğe bağlı `expectedStatus` parametresi ekledi (bayat sekme tespiti). Bu planın testleri o parametreyi vermeden çağırır; inceleme sayfasındaki karar formu ise mevcut formlar gibi `expectedStatus` göndermelidir.

- [ ] **Step 1: Yeşil olduğunu doğrula**

Run: `npm run typecheck && npm test && npm run build`
Expected: hata yok.

- [ ] **Step 2: Arayüzleri karşılaştır**

Şunların var olduğunu doğrula: `src/domain/ideas.ts` (`canDecideGo`, `Violation`, `IdeaStatus`), `src/db/client.ts` (`openDb`, `getDb`, `LOCAL_USER_ID`, `Db`), `src/db/schema.ts` (`users`, `ideas`, `decisions`, `events`), `src/services/ideas.ts` (`ideaService`, `NotFoundError`, `InvalidTransitionError`, `ValidationError` ve içeride `hasAcceptedBrief`), `src/ui/messages.tr.ts` (`violationText`, `t`), `src/app/fikirler/actions.ts`.

Ad ya da imza farklıysa repodaki gerçek adı kullan ve farkı bu dosyanın başına "Dilim 1 farkları" başlığıyla not et. Bu planı repoya uydur, repoyu plana değil.

---

### Task 1: Araştırma dosyası şeması ve doğrulaması (saf domain)

**Files:**
- Create: `src/domain/brief.ts`
- Test: `src/domain/brief.test.ts`

**Interfaces:**
- Produces:

```ts
export const ResearchBrief: z.ZodObject<...>;            // tasarım 7. bölümdeki alanlar
export type ResearchBrief = z.infer<typeof ResearchBrief>;
export type BriefIssue = { path: string; message: string };
export function parseBrief(input: unknown): { ok: true; brief: ResearchBrief } | { ok: false; issues: BriefIssue[] };
export function validateBrief(brief: ResearchBrief, researchingIdeaIds: string[]): BriefIssue[];
```

Şema tasarımın 7. bölümündekiyle aynıdır, şu sıkılaştırmalarla: `sourceUrl` `^https?://` ile başlar; `accessedAt` `YYYY-AA-GG` biçimindedir; `summary` ve `recommendation.rationale` kırpıldığında boş olamaz. `parseBrief` Zod hatalarını `path` (noktayla birleştirilmiş, ör. `competitors.0.sourceUrl`) ve `message` olarak döndürür.

- [ ] **Step 1: Başarısız testleri yaz**

```ts
import { expect, test } from 'vitest';
import { parseBrief, validateBrief } from './brief';

const src = { sourceUrl: 'https://example.com/a', accessedAt: '2026-12-01' };
const valid = (over: object = {}) => ({
  ideaId: 'i1', summary: 'Ajanslar geciken faturayı elle takip ediyor.',
  problem: { who: 'Küçük ajans kurucuları', pain: 'Geciken fatura', currentAlternatives: ['Excel'] },
  demandSignals: [{ claim: 'c', strength: 'weak', ...src }], trends: [],
  competitors: [{ name: 'A', gaps: ['g'], ...src }, { name: 'B', pricing: '9 $', gaps: [], ...src }],
  complaints: [], regulatory: [], platformOptions: [], risks: [], openQuestions: [],
  recommendation: { verdict: 'park', rationale: 'Talep işareti zayıf', confidence: 'low' },
  searchLog: ['invoice reminder alternatives'], ...over,
});
const paths = (input: unknown) => { const r = parseBrief(input); return r.ok ? [] : r.issues.map((i) => i.path); };

test('geçerli dosya ayrıştırılır', () => {
  expect(parseBrief(valid()).ok).toBe(true);
});

test.each([
  ['boş özet', { summary: '  ' }, 'summary'],
  ['javascript: linki', { competitors: [{ name: 'A', gaps: [], sourceUrl: 'javascript:alert(1)', accessedAt: '2026-12-01' }] }, 'competitors.0.sourceUrl'],
  ['data: linki', { demandSignals: [{ claim: 'c', strength: 'weak', sourceUrl: 'data:text/html,x', accessedAt: '2026-12-01' }] }, 'demandSignals.0.sourceUrl'],
  ['yanlış tarih biçimi', { demandSignals: [{ claim: 'c', strength: 'weak', sourceUrl: 'https://e.com', accessedAt: '01.12.2026' }] }, 'demandSignals.0.accessedAt'],
  ['bilinmeyen karar', { recommendation: { verdict: 'evet', rationale: 'r', confidence: 'low' } }, 'recommendation.verdict'],
  ['boş öneri gerekçesi', { recommendation: { verdict: 'go', rationale: ' ', confidence: 'low' } }, 'recommendation.rationale'],
])('şema reddeder: %s', (_n, over, path) => {
  expect(paths(valid(over))).toContain(path);
});

test('nesne olmayan girdi reddedilir', () => {
  expect(parseBrief('merhaba').ok).toBe(false);
  expect(parseBrief(null).ok).toBe(false);
});

test('validateBrief: fikir araştırmada olmalı', () => {
  const r = parseBrief(valid()); if (!r.ok) throw new Error('beklenmedik');
  expect(validateBrief(r.brief, ['i1'])).toEqual([]);
  expect(validateBrief(r.brief, ['baska'])).toEqual([{ path: 'ideaId', message: 'Bu fikir araştırmada değil' }]);
});

test('validateBrief: en az 2 rakip ya da en az 3 sorgu', () => {
  const one = [{ name: 'A', gaps: [], ...src }];
  const few = parseBrief(valid({ competitors: one, searchLog: ['q1', 'q2'] })); if (!few.ok) throw new Error('beklenmedik');
  expect(validateBrief(few.brief, ['i1'])).toEqual([{ path: 'competitors', message: 'En az 2 rakip ya da en az 3 arama sorgusu gerekli' }]);
  const enough = parseBrief(valid({ competitors: one, searchLog: ['q1', 'q2', 'q3'] })); if (!enough.ok) throw new Error('beklenmedik');
  expect(validateBrief(enough.brief, ['i1'])).toEqual([]);
});
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

Run: `npx vitest run src/domain/brief.test.ts`
Expected: FAIL, `./brief` bulunamadı.

- [ ] **Step 3: `src/domain/brief.ts` dosyasını yaz**

- [ ] **Step 4: Testlerin geçtiğini doğrula**

Run: `npx vitest run src/domain/brief.test.ts`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add src/domain/brief.ts src/domain/brief.test.ts
git commit -m "feat(domain): research brief schema and validation"
```

---

### Task 2: Öneri tablosu ve dosya servisi

**Files:**
- Create: `src/services/briefs.ts`, `drizzle/0002_*.sql` (üretilir)
- Modify: `src/db/schema.ts` (`suggestions` tablosu), `src/services/ideas.ts` (`hasAcceptedBrief`, karar anında bekleyen dosyanın süresini doldurma)
- Test: `src/services/briefs.test.ts`, `src/db/schema.test.ts` (iki ek satır)

**Interfaces:**
- Consumes: `parseBrief`, `validateBrief`, `ResearchBrief`, `BriefIssue` (Görev 1); `Db`, `ideaService`, hata sınıfları (Dilim 1).
- Produces:

```ts
export class BriefStateError extends Error { constructor(readonly suggestionId: string, readonly status: string) }

export type BriefRow = {
  id: string; ideaId: string; status: 'pending' | 'accepted' | 'rejected' | 'expired';
  source: string; brief: ResearchBrief; createdAt: Date; resolvedAt: Date | null;
};

export function briefService(db: Db, userId: string, now?: () => Date): {
  submit(input: unknown, source: string): { ok: true; suggestionId: string } | { ok: false; issues: BriefIssue[] };
  latestForIdea(ideaId: string): BriefRow | null;   // süresi dolmuş ve reddedilmiş olanlar dahil, en yeni kayıt
  accept(suggestionId: string): BriefRow;
  reject(suggestionId: string, reason: string): BriefRow;
};
```

`suggestions` tablosu:

| Sütun | Kısıt |
|---|---|
| `id` | PK |
| `owner_id` | → `users.id` |
| `idea_id` | → `ideas.id`, boş olabilir |
| `project_id` | boş olabilir |
| `kind` | `research_brief`, `decision_draft`, `plan_patch` |
| `payload` | JSON metni |
| `status` | `pending`, `accepted`, `rejected`, `expired`; varsayılan `pending` |
| `source` | boş olamaz (ör. `agent:claude-code`) |
| `created_at`, `resolved_at` | `resolved_at` boş olabilir |

CHECK: `(status = 'pending') = (resolved_at is null)`; `(idea_id is not null) + (project_id is not null) = 1`. İndeks `(owner_id, idea_id, status)`.

Davranış kararları:

- `submit`: `parseBrief` başarısızsa hataları döndürür. Sonra `validateBrief(brief, <bu kullanıcının araştırmadaki fikir kimlikleri>)`. Geçerse aynı fikrin bekleyen dosyası varsa `expired` yapar, yenisini `pending` olarak yazar. Olay: `brief.submitted`, `payload = { suggestionId, source }`; `actor`, `source` `agent:` ile başlıyorsa `agent`, değilse `user`.
- `accept`: yalnızca `pending` kabul edilir, değilse `BriefStateError`. Olay: `brief.accepted`, `actor = user`.
- `reject`: `reason` kırpılmış boşsa `ValidationError('reason')`; yalnızca `pending` reddedilir. Olay: `brief.rejected`, `payload = { suggestionId, reason }`.
- Başka kullanıcının ya da olmayan önerisi `NotFoundError`.
- `ideas.ts` içindeki `hasAcceptedBrief(idea)`: fikrin `research_started_at` değerinden sonra oluşturulmuş, `accepted` durumunda bir `research_brief` varsa `true`.
- `ideaService.decide` karar yazarken fikrin bekleyen dosyasını `expired` yapar.
- Her değişiklik ve olayı tek transaction'dadır.

- [ ] **Step 1: Başarısız testleri yaz**

```ts
import { beforeEach, expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb, type Db } from '@/db/client';
import { events, users } from '@/db/schema';
import { ideaService, NotFoundError, ValidationError } from './ideas';
import { briefService, BriefStateError } from './briefs';

const H = 3_600_000;
let db: Db; let clock: Date; let ideas: ReturnType<typeof ideaService>; let briefs: ReturnType<typeof briefService>; let ideaId: string;
const advance = (ms: number) => { clock = new Date(clock.getTime() + ms); };
const src = { sourceUrl: 'https://example.com/a', accessedAt: '2026-12-01' };
const brief = (over: object = {}) => ({
  ideaId, summary: 'Özet', problem: { who: 'w', pain: 'p', currentAlternatives: [] },
  demandSignals: [], trends: [], competitors: [{ name: 'A', gaps: [], ...src }, { name: 'B', gaps: [], ...src }],
  complaints: [], regulatory: [], platformOptions: [], risks: [], openQuestions: [],
  recommendation: { verdict: 'go', rationale: 'r', confidence: 'medium' }, searchLog: [], ...over,
});
const go = { verdict: 'go' as const, rationale: 'Kendi gerekçem', rejectedAlternative: 'Önce web' };
const lastEvent = () => db.select().from(events).all().at(-1)!;

beforeEach(() => {
  db = openDb(':memory:'); clock = new Date('2026-12-01T12:00:00Z');
  ideas = ideaService(db, LOCAL_USER_ID, () => clock); briefs = briefService(db, LOCAL_USER_ID, () => clock);
  ideaId = ideas.capture({ title: 'Fatura hatırlatıcı', importance: 3 }).id;
  advance(24 * H); ideas.startResearch(ideaId); advance(H);
});

test('gönderim: bekleyen öneri olarak kaydedilir, ajan olayı yazılır', () => {
  const r = briefs.submit(brief(), 'agent:claude-code');
  expect(r.ok).toBe(true);
  expect(briefs.latestForIdea(ideaId)).toMatchObject({ status: 'pending', source: 'agent:claude-code', resolvedAt: null });
  expect(lastEvent()).toMatchObject({ type: 'brief.submitted', actor: 'agent' });
});

test('geçersiz girdi ve araştırmada olmayan fikir reddedilir, kayıt oluşmaz', () => {
  expect(briefs.submit('bozuk', 'agent:x').ok).toBe(false);
  const pool = ideas.capture({ title: 'Havuzdaki', importance: 1 }).id;
  expect(briefs.submit(brief({ ideaId: pool }), 'agent:x')).toEqual({ ok: false, issues: [{ path: 'ideaId', message: 'Bu fikir araştırmada değil' }] });
  expect(briefs.submit(brief({ ideaId: 'yok' }), 'agent:x').ok).toBe(false);
  expect(briefs.latestForIdea(ideaId)).toBeNull();
});

test('ikinci gönderim ilkinin süresini doldurur', () => {
  const first = briefs.submit(brief(), 'agent:x'); advance(H);
  briefs.submit(brief({ summary: 'İkinci' }), 'agent:x');
  expect(briefs.latestForIdea(ideaId)).toMatchObject({ status: 'pending', brief: { summary: 'İkinci' } });
  expect(() => briefs.accept(first.ok ? first.suggestionId : '')).toThrow(BriefStateError);
});

test('kabul K3\'ü karşılar: go kararı istisnasız verilir', () => {
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
  expect(briefs.accept(s.suggestionId)).toMatchObject({ status: 'accepted', resolvedAt: clock });
  const r = ideas.decide(ideaId, go);
  expect(r.ok && r.overridden).toEqual([]);
});

test('ret gerekçe ister ve K3\'ü karşılamaz', () => {
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  expect(() => briefs.reject(s.suggestionId, '  ')).toThrow(ValidationError);
  expect(briefs.reject(s.suggestionId, 'Rakipler eksik')).toMatchObject({ status: 'rejected' });
  expect(JSON.parse(lastEvent().payload)).toMatchObject({ reason: 'Rakipler eksik' });
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
});

test('yeniden açılan fikirde eski kabul edilmiş dosya sayılmaz', () => {
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  briefs.accept(s.suggestionId);
  ideas.decide(ideaId, { verdict: 'parked', rationale: 'Şimdi değil' });
  advance(H); ideas.reopen(ideaId, 'Yeniden bakıyorum'); advance(24 * H); ideas.startResearch(ideaId);
  expect(ideas.decide(ideaId, go)).toEqual({ ok: false, violations: [{ rule: 'K3' }] });
});

test('karar bekleyen dosyanın süresini doldurur', () => {
  briefs.submit(brief(), 'agent:x');
  ideas.decide(ideaId, { verdict: 'no_go', rationale: 'Pazar küçük' });
  expect(briefs.latestForIdea(ideaId)).toMatchObject({ status: 'expired' });
});

test('sahiplik: başka kullanıcı ne gönderebilir ne kabul edebilir', () => {
  const s = briefs.submit(brief(), 'agent:x'); if (!s.ok) throw new Error('beklenmedik');
  db.insert(users).values({ id: 'other', name: 'Other', createdAt: clock }).run();
  const other = briefService(db, 'other', () => clock);
  expect(other.submit(brief(), 'agent:x').ok).toBe(false);
  expect(() => other.accept(s.suggestionId)).toThrow(NotFoundError);
});
```

`src/db/schema.test.ts` dosyasına eklenir:

```ts
test('suggestions: hedefsiz ve "pending" iken çözülmüş kayıt reddedilir', () => {
  const db = openDb(':memory:');
  const i = idea(); db.insert(ideas).values(i).run();
  const s = (over: object = {}) => ({ id: crypto.randomUUID(), ownerId: LOCAL_USER_ID, ideaId: i.id, kind: 'research_brief', payload: '{}', source: 'agent:x', createdAt: t0, ...over });
  expect(() => db.insert(suggestions).values(s({ ideaId: null })).run()).toThrow(/CHECK/);
  expect(() => db.insert(suggestions).values(s({ resolvedAt: t0 })).run()).toThrow(/CHECK/);
  db.insert(suggestions).values(s()).run();
});
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

Run: `npx vitest run src/services/briefs.test.ts`
Expected: FAIL, `./briefs` bulunamadı.

- [ ] **Step 3: Tabloyu ekle, migration üret**

Run: `npm run db:generate`
Expected: `drizzle/0002_*.sql` yalnızca `suggestions` tablosunu ve indeksini içerir.

- [ ] **Step 4: `src/services/briefs.ts` yaz, `src/services/ideas.ts` içinde `hasAcceptedBrief` ve karar anındaki süre doldurmayı tamamla**

- [ ] **Step 5: Testlerin geçtiğini doğrula**

Run: `npm run typecheck && npm test`
Expected: Dilim 1 testleri dahil hepsi geçer.

- [ ] **Step 6: Commit**

```bash
git add src/db src/services drizzle
git commit -m "feat(briefs): suggestions table and research brief service; K3 backed by accepted brief"
```

---

### Task 3: Komut satırı aracı

**Files:**
- Create: `src/cli/fos.ts`, `src/cli/main.ts`
- Test: `src/cli/fos.test.ts`
- Modify: `package.json` (`"fos": "tsx src/cli/main.ts"`, geliştirme bağımlılığı `tsx`), `.gitignore` (`data/` zaten dışarıda; `data/research/` için ek gerekmez)

**Interfaces:**
- Consumes: `ideaService`, `briefService`, `Db`.
- Produces:

```ts
// src/cli/fos.ts
export interface CliIo { out(line: string): void; err(line: string): void; readFile(path: string): string }
export function runCli(argv: string[], io: CliIo, deps: { db: Db; userId: string; now?: () => Date }): number; // çıkış kodu
// src/cli/main.ts: runCli'yi process.argv.slice(2), gerçek dosya sistemi ve getDb() ile çağırır, process.exit ile çıkar
```

Komutlar ve sabit metinler:

| Komut | Davranış |
|---|---|
| `idea list` | Araştırmadaki, havuzdaki ve karara bağlanan fikirleri sırayla, satır başına `<tam kimlik>  <durum>  <önem>  <başlık>` olarak yazar. Çıkış 0 |
| `idea show <id> --md` | Markdown: `# <başlık>`, `Durum: <durum>`, `Önem: <1-3>`, tek cümle açıklama, varsa son dosyanın durumu ve ret gerekçesi. Bilinmeyen kimlik: `Fikir bulunamadı`, çıkış 1 |
| `research submit <dosya> [--source <ad>]` | Dosyayı okur. Okunamıyorsa `Dosya okunamadı: <yol>`, 1 MB'tan büyükse `Dosya çok büyük (en fazla 1 MB)`, JSON değilse `Geçersiz JSON`; hepsinde çıkış 1. Doğrulama hatasında her satır `<path>: <message>`, çıkış 1. Başarıda `Kaydedildi: <suggestionId>. İlyas'ın onayını bekliyor.`, çıkış 0. `--source` verilmezse `agent:unknown` |
| diğer her şey | `Bilinmeyen komut` ve kullanım satırları, çıkış 2 |

- [ ] **Step 1: Başarısız testleri yaz**

```ts
import { beforeEach, expect, test } from 'vitest';
import { LOCAL_USER_ID, openDb, type Db } from '@/db/client';
import { ideaService } from '@/services/ideas';
import { briefService } from '@/services/briefs';
import { runCli } from './fos';

let db: Db; let clock: Date; let out: string[]; let err: string[]; let files: Record<string, string>; let ideaId: string;
const io = { out: (l: string) => out.push(l), err: (l: string) => err.push(l), readFile: (p: string) => { if (!(p in files)) throw new Error('ENOENT'); return files[p]; } };
const run = (...argv: string[]) => runCli(argv, io, { db, userId: LOCAL_USER_ID, now: () => clock });
const src = { sourceUrl: 'https://example.com/a', accessedAt: '2026-12-01' };
const brief = (over: object = {}) => JSON.stringify({
  ideaId, summary: 'Özet', problem: { who: 'w', pain: 'p', currentAlternatives: [] },
  demandSignals: [], trends: [], competitors: [{ name: 'A', gaps: [], ...src }, { name: 'B', gaps: [], ...src }],
  complaints: [], regulatory: [], platformOptions: [], risks: [], openQuestions: [],
  recommendation: { verdict: 'park', rationale: 'r', confidence: 'low' }, searchLog: [], ...over,
});

beforeEach(() => {
  db = openDb(':memory:'); clock = new Date('2026-12-01T12:00:00Z'); out = []; err = []; files = {};
  const ideas = ideaService(db, LOCAL_USER_ID, () => clock);
  ideaId = ideas.capture({ title: 'Fatura hatırlatıcı', importance: 3 }).id;
  clock = new Date(clock.getTime() + 24 * 3_600_000); ideas.startResearch(ideaId);
});

test('idea list tam kimliği ve başlığı yazar', () => {
  expect(run('idea', 'list')).toBe(0);
  expect(out.join('\n')).toContain(`${ideaId}  researching  3  Fatura hatırlatıcı`);
});

test('idea show --md bağlamı yazar; bilinmeyen kimlikte 1 döner', () => {
  expect(run('idea', 'show', ideaId, '--md')).toBe(0);
  expect(out.join('\n')).toContain('# Fatura hatırlatıcı');
  expect(out.join('\n')).toContain('Durum: researching');
  expect(run('idea', 'show', 'yok', '--md')).toBe(1);
  expect(err.at(-1)).toBe('Fikir bulunamadı');
});

test('research submit: geçerli dosya kaydedilir', () => {
  files['b.json'] = brief();
  expect(run('research', 'submit', 'b.json', '--source', 'agent:claude-code')).toBe(0);
  expect(out.at(-1)).toMatch(/^Kaydedildi: .+\. İlyas'ın onayını bekliyor\.$/);
  expect(briefService(db, LOCAL_USER_ID).latestForIdea(ideaId)).toMatchObject({ status: 'pending', source: 'agent:claude-code' });
});

test('research submit: hatalar okunur biçimde döner, kayıt oluşmaz', () => {
  files['tek-rakip.json'] = brief({ competitors: [{ name: 'A', gaps: [], ...src }] });
  files['bozuk.json'] = '{ bu json değil';
  files['buyuk.json'] = ' '.repeat(1_048_577);
  expect(run('research', 'submit', 'tek-rakip.json')).toBe(1);
  expect(err.at(-1)).toBe('competitors: En az 2 rakip ya da en az 3 arama sorgusu gerekli');
  expect(run('research', 'submit', 'bozuk.json')).toBe(1);
  expect(err.at(-1)).toBe('Geçersiz JSON');
  expect(run('research', 'submit', 'buyuk.json')).toBe(1);
  expect(err.at(-1)).toBe('Dosya çok büyük (en fazla 1 MB)');
  expect(run('research', 'submit', 'yok.json')).toBe(1);
  expect(err.at(-1)).toBe('Dosya okunamadı: yok.json');
  expect(briefService(db, LOCAL_USER_ID).latestForIdea(ideaId)).toBeNull();
});

test.each([
  [['idea', 'decide', 'x', 'go']], [['idea', 'start-research', 'x']], [['step', 'close', 'x']],
  [['research', 'accept', 'x']], [['override', 'K3']], [[]],
])('K7: %j komutu yoktur', (argv) => {
  expect(run(...argv)).toBe(2);
  expect(err[0]).toBe('Bilinmeyen komut');
});
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

Run: `npx vitest run src/cli/fos.test.ts`
Expected: FAIL, `./fos` bulunamadı.

- [ ] **Step 3: `src/cli/fos.ts` ve `src/cli/main.ts` yaz; `tsx` kur, `fos` betiğini ekle**

Run: `npm i -D tsx`

- [ ] **Step 4: Testlerin geçtiğini ve gerçek komutun çalıştığını doğrula**

Run: `npm test && npm run fos -- idea list`
Expected: testler geçer; komut gerçek veritabanındaki fikirleri listeler ya da boş çıktıyla 0 döner.

- [ ] **Step 5: Commit**

```bash
git add src/cli package.json package-lock.json
git commit -m "feat(cli): fos idea list/show and research submit; no decide or override commands"
```

---

### Task 4: Dosyayı inceleme ve kabul ekranı

**Files:**
- Create: `src/app/fikirler/[id]/page.tsx`, `src/app/fikirler/[id]/brief-view.tsx`, `src/app/fikirler/[id]/brief-actions.tsx`, `src/app/fikirler/copy-button.tsx`
- Modify: `src/app/fikirler/actions.ts` (iki action), `src/app/fikirler/idea-row.tsx` (araştırmadaki satır), `src/ui/messages.tr.ts`
- Test: `src/ui/messages.test.ts` (ek)

**Interfaces:**
- Consumes: `briefService`, `BriefRow`, `BriefStateError` (Görev 2); Dilim 1'in `ActionState` türü ve action kalıbı.
- Produces:

```ts
// src/ui/messages.tr.ts
export function researchHandoffPrompt(ideaId: string): string;
// src/app/fikirler/actions.ts
export async function acceptBriefAction(prev: ActionState | null, form: FormData): Promise<ActionState>;  // suggestionId
export async function rejectBriefAction(prev: ActionState | null, form: FormData): Promise<ActionState>;  // suggestionId, reason
```

- [ ] **Step 1: Mesaj testini yaz**

```ts
test('ajana verilecek istem', () => {
  expect(researchHandoffPrompt('abc-123')).toBe('idea-research skill\'ini kullanarak abc-123 kimlikli fikri araştır ve dosyayı gönder.');
});
```

- [ ] **Step 2: Başarısız olduğunu doğrula, metni ekle, geçtiğini doğrula**

Run: `npx vitest run src/ui/messages.test.ts`

Ek sabit metinler: `t.briefWaiting = 'Dosya bekleniyor'`, `t.briefArrived = 'Dosya geldi, karar bekliyor'`, `t.briefRejected = 'Dosya reddedildi, yenisi bekleniyor'`, `t.handToAgent = 'Ajana ver'`, `t.copied = 'Kopyalandı'`, `t.aiSuggestion = 'AI önerisi'`, `t.weakSignal = 'zayıf sinyal'`, `t.acceptBrief = 'Dosyayı kabul et'`, `t.rejectBrief = 'Reddet'`.

- [ ] **Step 3: Action'ları yaz**

`BriefStateError` ve `NotFoundError` → `{ ok: false, stale: true }`; `ValidationError` → `fieldError`. Başarıda `/fikirler` ve `/fikirler/[id]` yeniden doğrulanır.

- [ ] **Step 4: Fikirler satırını ve inceleme sayfasını yaz**

Araştırmadaki satır dosya durumunu gösterir. Dosya yokken ya da reddedilmişken tek birincil eylem "Ajana ver"dir: `researchHandoffPrompt(ideaId)` metnini panoya kopyalar ve "Kopyalandı" yazar (hedef 7: iki hamle). Bekleyen dosya varken tek birincil eylem "İncele"dir ve `/fikirler/[id]` sayfasına gider.

İnceleme sayfası, sırayla: özet; problem; talep işaretleri, rakipler, şikâyetler ve regülasyon tabloları (her satırda kaynak linki yeni sekmede, `rel="noopener noreferrer"`, yanında erişim tarihi); trendler "zayıf sinyal" etiketiyle; riskler; açık sorular; yapılan aramalar katlanmış. Ajanın önerisi ayrı bir kutuda ve "AI önerisi" etiketiyle durur. Altta "Dosyayı kabul et" ve gerekçe isteyen "Reddet".

Dosya kabul edildikten sonra aynı sayfada Dilim 1'in karar formu açılır; gerekçe alanı boştur. Sayfa veritabanını istek anında okur (Dilim 1'deki kalıp).

- [ ] **Step 5: Doğrula**

Run: `npm run typecheck && npm test && npm run build`
Expected: hepsi geçer.

- [ ] **Step 6: Tarayıcıda mutlu yol**

Araştırmadaki fikirde "Ajana ver" metni panoya düşer. Elle hazırlanan geçerli bir dosya `npm run fos -- research submit` ile gönderilir; satır "Dosya geldi, karar bekliyor" olur. İnceleme sayfasında linkler yeni sekmede açılır, öneri kutusu etiketlidir. Kabul edilince go kararı K3 uyarısı olmadan verilir. Arayüz `web-design-guidelines` skill'iyle bir kez denetlenir.

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "feat(ui): research brief review, accept/reject and agent hand-off prompt"
```

---

### Task 5: `idea-research` skill'i

**Files:**
- Create: `.claude/skills/idea-research/SKILL.md`, `.agents/skills/idea-research/SKILL.md`
- Modify: `AGENTS.md` (Komutlar bölümüne `npm run fos`, Dokümanlar bölümüne skill)

- [ ] **Step 1: Skill dosyalarının yerinde olduğunu doğrula**

`.claude/skills/idea-research/SKILL.md` ve `.agents/skills/idea-research/SKILL.md` repoda hazırdır ve aynı içeriktedir. İçeriklerini değiştirme ve yeniden yazma.

- [ ] **Step 2: Skill'deki iskeletin şemayla uyumunu teste bağla**

`src/domain/brief.test.ts` dosyasına eklenir:

```ts
import { readFileSync } from 'node:fs';

test('skill iskeleti şemayla uyumlu', () => {
  const md = readFileSync('.claude/skills/idea-research/SKILL.md', 'utf8');
  const json = md.split('## 6. Dosya iskeleti')[1].match(/```json\r?\n([\s\S]*?)```/)![1];
  const skeleton = JSON.parse(json);
  const filled = { ...skeleton, summary: 'x', recommendation: { ...skeleton.recommendation, rationale: 'x' } };
  expect(parseBrief(filled).ok).toBe(true);
});
```

Run: `npx vitest run src/domain/brief.test.ts`
Expected: PASS. Başarısızsa iskelet ile şema uyuşmuyordur; ikisini de değiştirme, farkı raporla ve dur.

- [ ] **Step 3: Commit**

```bash
git add .claude/skills/idea-research .agents/skills/idea-research AGENTS.md src/domain/brief.test.ts
git commit -m "feat(skill): idea-research skill for Claude Code and Codex"
```

---

## Dilim sonu

Dilim, İlyas'ın gerçek bir fikri kapıdan geçtiğinde biter: fikir araştırmaya alınır, "Ajana ver" ile bir ajan oturumuna verilir, ajan dosyayı gönderir, İlyas inceleyip kabul ya da reddeder ve kararını kendi gerekçesiyle yazar. Bu bir kez uçtan uca yapılmadıysa dilim bitmemiştir, testler geçse bile.

İlk gerçek kullanımdan sonra not edilecekler: araştırma kaç dakika sürdü, doğrulayıcı kaç kez geri çevirdi, dosyada işe yaramayan bölüm var mı. Bunlar Dilim 3 planından önce skill'i düzeltmek için kullanılır.
