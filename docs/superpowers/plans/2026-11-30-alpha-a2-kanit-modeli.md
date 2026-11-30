# ALPHA-A2: fikir kanıtı modeli (telefon, veri ve alan)

| | |
|---|---|
| Sınıf | `risk:orta`: Drift v2 → v3 geçişi; yalnız yeni tablo, var olan tablolar değişmez |
| Yetki | `YETKILER.md` Y-017, Y-028 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-alpha-a2` |
| Rapor | `docs/superpowers/reports/2026-11-30-alpha-a2-kanit-modeli-rapor.md` |
| Program | `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md` §3 |
| Paralel iş | Codex işi (TESLİM-1 ya da YEDEK-1, yalnız `bridge/**`); yazma kapsamları ayrık |

## Beş satır

- **Sonuç:** Her fikir kaynaklı kanıt taşır.
  - Kanıt kurucunun elle girdiği bir gözlem ya da kabul edilmiş araştırma dosyasından aktarılmış bir satır olabilir.
  - Kanıt fikri destekler ya da fikirle çelişir.
  - Aynı kanıt ikinci kez yazılmaz.
  - Fikirler kanıt puanına göre belirlenimci sıralanır.
- **Neden:** K-047 Alpha. Bugün kanıt yalnız araştırma dosyasının içinde duruyor. Çelişen kanıt, elle giriş, tekrar eleme ve sıralama yok (program §1).
- **En küçük kanıt:** alan, şema, geçiş ve depo testleri yeşil; mevcut testler değişmeden geçer.
- **Maliyet:** tek oturum, tahmin 60–90 dk. Kurucu yükü yok.
- **Sonraki:** A3 (ekran ve kısa liste) bu işin depo arayüzünü kullanır.

## Sözleşme

### 1. Tablo `idea_evidence` (`schema.drift`)

Ad `evidence` değil: o ad `docs/flutter/KAPSAM.md` §4.2'de proje adımı kanıtına ayrılmış.

| Sütun | Tanım |
|---|---|
| `id` | TEXT PK (UUID) |
| `owner_id` | FK `users` |
| `idea_id` | NOT NULL, FK `ideas` |
| `kind` | `manual` ya da `brief` |
| `polarity` | `supports` ya da `contradicts` |
| `strength` | `weak`, `medium` ya da `strong` |
| `claim` | kırpılmış, 1–280 karakter |
| `source_ref` | kırpılmış, 1–500 karakter; adres ya da etiket |
| `observed_at` | INTEGER, `UtcMillisConverter` |
| `brief_suggestion_id` | FK `suggestions`, boş olabilir |
| `dedupe_key` | NOT NULL |
| `created_at` | INTEGER, `UtcMillisConverter` |

Kısıtlar mevcut biçimde (`CONSTRAINT idea_evidence_<ad> CHECK`):
- `kind = 'brief'` ⇔ `brief_suggestion_id` dolu.
- `UNIQUE (owner_id, idea_id, dedupe_key)`.
- İndeks `(owner_id, idea_id)`.

Düzenleme ve silme bu dilimde yok.

### 2. Geçiş v2 → v3

- `schemaVersion => 3`.
- `stepByStep` içinde `from2To3`; tablo ve indeks oluşur.
- Yeniden koşulabilir olmalı (`app_database.dart:23-25`'teki not ve `from1To2` örneği).
- Üretilenler yeniden üretilir:
  - `dart run drift_dev make-migrations`: `drift_schemas/founder_os/drift_schema_v3.json`, `app_database.steps.dart`, `test/drift/founder_os/generated/**`.
  - `dart run build_runner build --delete-conflicting-outputs`.

### 3. Alan (`mobile/lib/domain/evidence/`)

Saf kod: yalnız `mobile/AGENTS.md` l.56'daki içe aktarımlar; `DateTime.now()` yok; Türkçe cümle kurulmaz.

- `Evidence`, `EvidenceKind`, `Polarity` ve var olan `Strength` (`domain/brief/research_brief.dart`).
- **`dedupeKey(sourceRef, claim, polarity)`:**
  - Kaynak adres ise:
    - yalnız şema ve alan adı küçük harfe çevrilir;
    - `#…`, `utm_*` parametreleri ve yolun sonundaki tek `/` atılır;
    - yol, öteki sorgu parametreleri ve onların sırası korunur.
  - Kaynak adres değilse kırpılır, boşluklar teke indirilir.
  - İddia metninde boşluklar teke indirilir, metin kırpılır ve `toLowerCase()` uygulanır.
  - Anahtar `"$kaynak\n$iddia\n${polarity.json}"`.
- **Tekrar politikası (R2):**
  - **Zıt yön:** yön anahtarın parçasıdır. Aynı kaynak ve iddia zıt yönle gelirse iki kayıt da saklanır. Çelişki kaybolmaz; puan giriş sırasından bağımsızdır.
  - **Aynı anahtar:** ikinci kez gelirse türü (`manual`, `brief`) ve gücü ne olursa olsun ilk kayıt kalır. İkinci deneme görünür biçimde reddedilir:
    - elle girişte `DuplicateEvidenceError`, var olan kaydın türünü ve gücünü taşır;
    - aktarımda atlanan sayı döner.
  - **Açık sınır:** aynı anahtar farklı güçle iki kez gelirse kalan güç ilk kaydınkidir. Bu dilimde düzenleme yok; kurucu bunu ekranda görür.
- **`summarize(List<Evidence>)`:**
  - `EvidenceSummary{supports, contradicts, score}`.
  - Ağırlık: `weak` 1, `medium` 2, `strong` 3. Destekleyen artı, çelişen eksi.
- **`rankIdeas(ideas, summaries)`:**
  - Sıra: puan büyükten küçüğe, `importance` büyükten küçüğe, `pooledAt` eskiden yeniye, `id`.
  - Giriş sırası sonucu değiştirmez.
- **`evidenceFromBrief(ResearchBrief, suggestionId)`:**
  - `demandSignals`: `supports`, kendi gücüyle, `claim` alanıyla.
  - `complaints`: `supports`, `weak`, `claim = "$theme: $paraphrase"`.
  - Kaynak `sourceUrl`; `observed_at` = `accessedAt` gününün UTC gece yarısı.

### 4. Depo

Arayüz `domain/evidence/evidence_repository.dart`, uygulama `data/evidence/drift_evidence_repository.dart`. Kurucu yöntem ve kurallar `drift_brief_repository.dart` ile aynı (`_userId`, `_clock`, `newId`, sahip süzgeci, aynı işlemde olay).

- `watchForIdea(ideaId)`.
- `Stream<Map<String, EvidenceSummary>> watchSummaries()`: tabloya her yazımda yeni değer verir. A3'ün havuz sırası bu akıştan beslenir.
- `Stream<bool> watchImportable(ideaId)` ve `importFromBrief` **aynı seçimi** kullanır (R2).
  - Seçim, `drift_idea_repository.dart` içindeki `_hasAcceptedBrief` ile aynı koşuldur: `kind = research_brief`, `status = accepted`, `created_at >= idea.research_started_at`, aynı sahip ve fikir.
  - Birden çok kayıt uyarsa en yeni `created_at` alınır; o da eşitse `id`.
  - Seçim tek bir yardımcıda yazılır; iki yöntem de onu çağırır.
- `addManual({ideaId, polarity, strength, claim, sourceRef, observedAt})`:
  - Geçersiz alan: `ValidationError`. Tekrar: yeni `DuplicateEvidenceError` (`idea_errors.dart`). Fikir yoksa: `NotFoundError`.
  - Olay `idea_evidence.added` {evidenceId, kind, polarity}, aktör `user`.
- `importFromBrief(ideaId)`:
  - Dosya yukarıdaki seçimle alınır; yoksa `BriefStateError`.
  - Tekrarlar atlanır. Tek işlemdir; `({int added, int skipped})` döner.
  - `added > 0` ise tek olay yazılır: `idea_evidence.imported` {suggestionId, added, skipped}.
  - `added = 0` ise durum değişmemiştir: ne kayıt ne olay yazılır. İkinci çağrı bu yüzden `added = 0` döner.
  - Olay yazımı başarısız olursa işlemdeki bütün kanıtlar geri alınır.
- Sağlayıcılar:
  - `presentation/evidence/evidence_providers.dart`: `evidenceRepositoryProvider`, `briefRepositoryProvider` örneği gibi.
  - `app/bootstrap.dart`'ta bağlanır.

### 5. Belge

`docs/flutter/KAPSAM.md` §4.1'deki olay tipleri listesine iki yeni tip bu planın PR'ında eklenmiştir.

### 6. Canlı veri

- Ajan telefona ve canlı veritabanına dokunmaz.
- Geçiş yalnız tablo ekler.
- Telefonda yedek mekanizması yok (tarama: `mobile/lib` içinde yedek kodu bulunmadı). APK'yı kurucunun telefonuna kurmak ayrı bir karardır; o karar yedek yolunu da içerir (program §3, aday).

## Kapsam

**Değişir:**
- `mobile/lib/data/db/schema.drift`, `app_database.dart` ve üretilen dosyaları;
- `mobile/drift_schemas/**`;
- yeni `mobile/lib/domain/evidence/**` ve `mobile/lib/data/evidence/**`;
- `mobile/lib/domain/ideas/idea_errors.dart` (yalnız yeni hata);
- yeni `mobile/lib/presentation/evidence/evidence_providers.dart`;
- `mobile/lib/app/bootstrap.dart` (yalnız bağlama);
- `mobile/test/**`;
- rapor.

**Dokunulmaz:** `bridge/**`, `src/**`, öteki ekranlar, `app_tr.arb`, `pubspec.yaml` ve kilit dosyası, var olan tabloların tanımı.

## Görevler

- [ ] **Görev 1: alan (sözleşme 3).** Önce testler. Test matrisi:
  - İki kaynak türü. Boş `demandSignals` ve `complaints` kayıt üretmez.
  - Anahtar eşliği:
    - şema ya da alan adında büyük harf, `#`, `utm_*` ve sondaki `/` farkı aynı anahtarı verir;
    - yol farkı ve izleme dışı sorgu farkı ayrı anahtar verir.
  - Aynı kaynak ve iddia zıt yönle iki kayıt olur; iki giriş sırasında da puan aynıdır.
  - Güçlü destek, orta çelişki ve zayıf çelişki: puan `3 − 2 − 1 = 0`.
  - `rankIdeas`:
    - üç farklı giriş sırasında aynı sonuç;
    - puan, önem ve tarih eşitse `id` belirler;
    - özeti olmayan fikir 0 sayılır.
  - 280/281 ve 500/501 karakter sınırları.
  - Codex CTO matrisi (#154 yorum 7280451930) bu listeye dahildir.
- [ ] **Görev 2: şema ve geçiş (sözleşme 1–2).**
  - `schema_test.dart`: her CHECK, FK ve UNIQUE ihlali reddedilir. `brief` ⇔ `brief_suggestion_id` koşulu iki yönde de sınanır.
  - `migration_test.dart`:
    - `migrateAndValidate` döngüsü v1 → v3 ve v2 → v3 geçişlerini kapsar.
    - `testWithDataIntegrity` v2 → v3: fikstürde iki sahip, bir fikir, bir dosya, bir karar ve olaylar bulunur. Kimlikler, sahipler ve değerler korunur.
  - Dosya üzerinde v2 → v3 için mevcut üç dava: veri korunur ve `events` hâlâ yalnız eklenir; yarım kalmış geçiş; yeniden açılış.
- [ ] **Görev 3: depo (sözleşme 4).** Bellek içi veritabanı ve `FixedClock`.
  - **Elle ekleme:**
    - geçerli ekleme;
    - tekrar hatası (yeni kayıt ve olay yazılmaz);
    - geçersiz alanlar;
    - başka sahibin ya da var olmayan fikrin kimliği.
  - **Sahiplik:** başka sahibin kaydı `watchForIdea` ve `watchSummaries` akışlarında görünmez.
  - **İçe aktarma:**
    - geçerli kabul edilmiş dosya aktarılır;
    - bekleyen, reddedilmiş ya da önceki araştırma turunda kabul edilmiş dosyada hata;
    - **eski kabul edilmiş dosya ile yeni bekleyen dosya** birlikteyken `watchImportable` ve `importFromBrief` aynı sonucu verir;
    - başka fikrin ya da başka sahibin dosyası alınmaz;
    - art arda iki çağrıda ikincisi `added = 0` döner ve olay yazmaz.
  - **Geri alma:** testte `events` tablosuna yalnız `idea_evidence.imported` eklemesini reddeden geçici bir tetikleyici kurulur. Aktarım hata verir ve hiçbir kanıt kalmaz.
  - **Olaylar:** tip, aktör, sahip, fikir ve yükteki sayılar.
- [ ] **Görev 4: teslim.**
  - `mobile` klasöründe: `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`.
  - Test sayısı önce ve sonra.
  - Taslak PR, issue'ya tek satır, dur.

## Global Constraints

- Kök `AGENTS.md`, `mobile/AGENTS.md`, `docs/flutter/KURALLAR.md`.
- Cihaz ve köprü çalıştırılmaz. Yeni paket yok. Kullanıcı metni yok (ekran A3'te).
- Alt ajan Y-028 (c) ile: yazan alt ajanlar sırayla, aynı worktree'de; dal, PR ve rapor tek.
- En çok bir düzeltme turu.
- Sözleşmeyle kod çelişirse tahminle ilerlenmez: rapora "takıldı" yazılır ve durulur.

## Kabul

- Mimar farkı okur, denetimleri kendi kopyasında koşar. Codex CTO test matrisini karşı inceler.
- `risk:orta`: aynı SHA için denetçinin ACCEPT'i de gerekir.
- Birleştirme: Y-019.
