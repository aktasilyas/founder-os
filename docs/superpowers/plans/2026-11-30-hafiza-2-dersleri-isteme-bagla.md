# HAFIZA-2: geçmiş dersleri görev tanımı ve ilk yazım istemine bağlamak (köprü)

Sınıf: `risk:orta` (ajanların istemi değişir). Yetki: `YETKILER.md` Y-027 (PR #128 birleşince). Karar: K-044 sıra 3, K-046. Uygulayan: **Codex (Codex Cloud)**, tek görev. Dal: Codex'in açtığı `is/<no>-hafiza-2`. Rapor: `docs/superpowers/reports/2026-11-30-hafiza-2-dersleri-isteme-bagla-rapor.md`, PR içinde. Codex issue'ya yazmaz.

## Beş satır

- **Sonuç:** Mimarın görev tanımı (`Spec`) ve geliştiricinin ilk yazım (`Develop`/`Initial`) istemlerine "Geçmiş dersler:" bölümü eklenir. Bölümde, bütün projelerin tamamlanmış inceleme işlerinden `CompanyMemory.Lessons` ile çıkan en çok 5 satır olur. Ders yoksa bölüm hiç yazılmaz.
- **Neden:** K-044 sıra 3 (şirket hafızası). HAFIZA-1 kuralı sabitledi (PR #127). Bu dilim kuralı kullanıma sokar: ekip, aynı inceleme bulgusunu her projede yeniden yapmaz.
- **En küçük kanıt:** `PromptBuilder` ve `JobWorker` testleri yeşil. Dersler `Spec` ve `Develop`/`Initial`'da var. `VerifyFix`, `ReviewFix`, `UserFix`, `Review` ve maddesiz eski işlerde yok. Ders yoksa istem bugünküyle bayt bayt aynı.
- **Maliyet:** Codex'te tek görev, tahmin 30–60 dk. Kurucu yükü: görevi başlatmak.
- **Dur:** Değişiklik şema, `IJobStore`'a yeni yöntem ya da telefonun okuduğu bir alan gerektirirse dur ve rapora yaz.

## Sözleşme

1. `PromptContext`'e son parametre olarak `IReadOnlyList<string> Lessons` eklenir; varsayılanı boş liste. Mevcut çağrılar derlenmeye devam eder.
2. `PromptBuilder.Build`: iş `Spec` ise ya da `Develop` ve `Reason == Initial` ise ve `Lessons` boş değilse, aşamaya özgü satırlardan sonra şu satırlar eklenir: önce `Geçmiş dersler (önceki incelemelerde tekrar eden bulgular):`, sonra her ders için `- <ders>`. `PromptBuilder` saf kalır.
3. `JobWorker.PromptAsync`: yalnız bu iki durumda dersleri toplar. Kaynak, `ListProjectsAsync` ve `ListArchivedProjectsAsync` ile bulunan her projenin `ListAsync` çıktısındaki işlerdir. Koşul: `Stage == Review`, `Status` `Done` ya da `Approved`, `Quality` dolu, `FeatureSeq` dolu, `Quality.Issues` boş değil. Her biri `LessonSource(ProjectId, FeatureSeq, Quality.Issues, UpdatedAt)` olur. O an koşan iş dahil edilmez. Okuma hatası istemi bozmaz: hata günlüğe yazılır, ders listesi boş kalır.
4. Yeni depolama yöntemi, dosya okuma ya da ağ yok.

## Kapsam

Değişir: `bridge/src/FounderOs.Bridge/Application/PromptBuilder.cs`, `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (yalnız `PromptAsync` ve gerekirse küçük bir yardımcı), `bridge/tests/FounderOs.Bridge.Tests/Application/PromptBuilderTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/` altında ilgili `JobWorker` istem testi, rapor.

Dokunulmaz: `Domain/CompanyMemory.cs` (HAFIZA-1, olduğu gibi kullanılır), `IJobStore` ve uygulamaları, şema, `Api/**`, `mobile/**`, `src/**`, paket ve kilit dosyaları, yönetim belgeleri.

## Görevler

- [ ] **Görev 1, istem:** `PromptContext.Lessons` ve `PromptBuilder` bölümü. Testler: iki uygun durumda bölüm var; altı uygun olmayan durumda yok; ders yoksa istem bugünküyle aynı.
- [ ] **Görev 2, toplama:** `PromptAsync`'te ders toplama. Test: iki projede aynı bulgu (iki ayrı iş) `Spec` isteminde çıkar; tek işteki bulgu çıkmaz; arşivlenmiş proje sayılır; okuma hatasında istem derslersiz kurulur.
- [ ] **Görev 3, teslim:** `bridge/` altında `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet format --verify-no-changes`, `dotnet test`. Linux'ta Windows'a özgü 6 testin düşmesi beklenir (HAFIZA-1 raporu); bunlar dışında yeni bir düşen test olmamalı. Rapora komutlar, son satırlar ve test sayıları yazılır. PR açılır, birleştirilmez.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Sır, belirteç ve kullanıcı yolu yazılmaz. Yeni paket yok. Köprü ve ajan çalıştırılmaz. Yalnız "Kapsam" bölümündeki dosyalar. En çok bir düzeltme turu; ikinci tur gerekirse iş Claude Code'a devredilir (K-046).

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında (Windows) koşar. `risk:orta`: aynı SHA için denetçi ACCEPT'i şart. Birleştirme: Y-027 şart 6.
