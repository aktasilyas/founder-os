# Founder OS Dilim 2 Düzeltmeleri Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** İlk gerçek kullanımdan önce araştırma dosyasındaki iki zayıflığı kapatmak: içi boş kaynak linki şemadan geçmesin, inceleme sayfasında kaynağın alan adı görünsün.

**Architecture:** Değişiklik saf domain'deki şema kuralı ile arayüz metin modülündeki bir yardımcı fonksiyonla sınırlıdır. Veritabanı, servis ve komut satırı aracı değişmez.

**Tech Stack:** Dilim 2 ile aynı.

**Spec:** `docs/superpowers/specs/2026-11-24-founder-os-design.md` (3. bölüm, "Olmaması gerekenler": kaynaksız iddia kanıt gibi görünmemeli). Açık konular: `docs/superpowers/ACIK-KONULAR.md`, A1 ve A2.

## Global Constraints

- `AGENTS.md` içindeki Kurallar ve Çalışma protokolü geçerlidir: bu plan için `docs/superpowers/reports/2026-11-24-dilim-2-duzeltmeler-rapor.md` tutulur, her görevden sonra push edilir.
- `.claude/skills/idea-research/SKILL.md` ve `.agents/skills/idea-research/SKILL.md` değiştirilmez. İskelet artık boş dizilerle gelir; `skill iskeleti şemayla uyumlu` testi sıkı kuralla da geçmelidir.
- Kaynak linki kuralı: `http:` ya da `https:` şeması, ayrıştırılabilir adres, içinde nokta olan bir alan adı.

## Review Focus

1. **Şeması doğru ama içi boş adres** (`https://`, `https://ornek`): reddedilir. Test: Görev 1.
2. **Tam adres** (alt alan adı, sorgu dizesi, `http:`): kabul edilir. Test: Görev 1.
3. **Ayrıştırılamayan adres etiketi:** inceleme sayfası çökmez, "kaynak" yazar. Test: Görev 2.

---

### Task 1: Kaynak linki tam bir adres olmalı (A1)

**Files:**
- Modify: `src/domain/brief.ts` (`SourceUrl`)
- Test: `src/domain/brief.test.ts`

**Interfaces:**
- Produces: `SourceUrl` kuralı değişir; dışa aktarılan adlar ve `BriefIssue` biçimi aynı kalır. Hata mesajı: `Kaynak linki http(s) ile başlayan tam bir adres olmalı`.

- [ ] **Step 1: Başarısız testleri ekle**

```ts
test.each([
  ['yalnız şema', 'https://'],
  ['noktasız alan adı', 'https://ornek'],
  ['boşluklu adres', 'https://ornek .com/a'],
  ['şemasız', 'ornek.com/a'],
])('kaynak linki tam adres olmalı: %s', (_n, url) => {
  const one = [{ name: 'A', gaps: [], sourceUrl: url, accessedAt: '2026-12-01' }];
  expect(paths(valid({ competitors: one }))).toContain('competitors.0.sourceUrl');
});

test('tam adres kabul edilir', () => {
  const ok = [
    { name: 'A', gaps: [], sourceUrl: 'http://sub.ornek.com.tr/yol?x=1#b', accessedAt: '2026-12-01' },
    { name: 'B', gaps: [], sourceUrl: 'https://news.ycombinator.com/item?id=1', accessedAt: '2026-12-01' },
  ];
  expect(parseBrief(valid({ competitors: ok })).ok).toBe(true);
});
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

Run: `npx vitest run src/domain/brief.test.ts`
Expected: `yalnız şema` ve `noktasız alan adı` satırları FAIL.

- [ ] **Step 3: `SourceUrl` kuralını sıkılaştır**

`new URL()` ile ayrıştır; şema `http:` ya da `https:` olmalı ve `hostname` nokta içermeli. `new URL` saf bir ayrıştırıcıdır, domain'in saflık kuralını bozmaz.

- [ ] **Step 4: Bütün testlerin geçtiğini doğrula**

Run: `npm run typecheck && npm test`
Expected: `skill iskeleti şemayla uyumlu` dahil hepsi geçer.

- [ ] **Step 5: Raporu güncelle, commit ve push**

```bash
git add src/domain/brief.ts src/domain/brief.test.ts docs/superpowers/reports
git commit -m "fix(domain): source links must be full http(s) URLs with a host"
git push
```

---

### Task 2: Kaynak linkinde alan adı görünsün (A2)

**Files:**
- Modify: `src/ui/messages.tr.ts` (`sourceLabel`), `src/app/fikirler/[id]/brief-view.tsx` (`Source` bileşeni)
- Test: `src/ui/messages.test.ts`

**Interfaces:**
- Produces:

```ts
// src/ui/messages.tr.ts
export function sourceLabel(url: string): string; // alan adı, baştaki "www." atılmış; ayrıştırılamazsa t.briefSourceLink
```

- [ ] **Step 1: Başarısız testi ekle**

```ts
test('kaynak etiketi alan adını gösterir', () => {
  expect(sourceLabel('https://www.reddit.com/r/saas/comments/1')).toBe('reddit.com');
  expect(sourceLabel('https://news.ycombinator.com/item?id=1')).toBe('news.ycombinator.com');
  expect(sourceLabel('bozuk adres')).toBe('kaynak');
});
```

- [ ] **Step 2: Başarısız olduğunu doğrula, fonksiyonu yaz, geçtiğini doğrula**

Run: `npx vitest run src/ui/messages.test.ts`

- [ ] **Step 3: `Source` bileşeninde etiketi kullan**

Link metni `sourceLabel(url)` olur; tam adres `title` özniteliğinde kalır. Diğer öznitelikler (`target`, `rel`) değişmez.

- [ ] **Step 4: Doğrula**

Run: `npm run typecheck && npm test && npm run build`
Expected: hepsi geçer.

- [ ] **Step 5: Raporu "bitti" yap, commit ve push**

```bash
git add src/ui src/app docs/superpowers/reports
git commit -m "feat(ui): show the source host on research brief links"
git push
```
