# HAFIZA-2: geçmiş dersleri görev tanımı ve ilk yazım istemine bağlamak (köprü)

Sınıf: `risk:orta` (ajanların istemi değişir). Yetki: `YETKILER.md` Y-027 (PR #128 birleşince). Karar: K-044 sıra 3, K-046. Uygulayan: **Codex (Codex Cloud)**, tek görev. Dal: Codex'in açtığı `is/<no>-hafiza-2`. Rapor: `docs/superpowers/reports/2026-11-30-hafiza-2-dersleri-isteme-bagla-rapor.md`, PR içinde. Codex issue'ya yazmaz.

## Beş satır

- **Sonuç:** Mimarın görev tanımı (`Spec`) ve geliştiricinin ilk yazım (`Develop`/`Initial`) istemlerine "Geçmiş dersler:" bölümü eklenir. Bölümde, bütün projelerin tamamlanmış inceleme işlerinden `CompanyMemory.Lessons` ile çıkan en çok 5 satır olur. Ders yoksa bölüm hiç yazılmaz.
- **Neden:** K-044 sıra 3 (şirket hafızası). HAFIZA-1 kuralı sabitledi (PR #127). Bu dilim kuralı kullanıma sokar: ekip, aynı inceleme bulgusunu her projede yeniden yapmaz.
- **En küçük kanıt:** `PromptBuilder` ve `JobWorker` testleri yeşil. Dersler `Spec` ve `Develop`/`Initial`'da var. `VerifyFix`, `ReviewFix`, `UserFix`, `Review` ve maddesiz eski işlerde yok. Ders yoksa istem bugünküyle bayt bayt aynı.
- **Maliyet:** Codex'te tek görev, tahmin 30–60 dk. Kurucu yükü: görevi başlatmak.
- **Dur:** Değişiklik şema, `IJobStore`'a yeni yöntem ya da telefonun okuduğu bir alan gerektirirse dur ve rapora yaz.

## Sözleşme

0. **Güvenlik sınırı (denetçi `HAFIZA-2/PLAN` T1, PR #129 yorum 7273138391):** `QualityGate` bulguları dinamik içerik taşır (dosya yolu, paket adı, sayı, inceleyicinin bulgu metni). Ham bulgu metni hiçbir zaman başka bir istemde yer almaz. Yeni saf dosya `bridge/src/FounderOs.Bridge/Domain/LessonCategories.cs`, `public static string? Of(string issue)` sunar. Fonksiyon bulgunun başını `QualityGate`'in sabit önekleriyle (ordinal `StartsWith`) eşler ve kodda tanımlı **sabit** ders metnini döndürür; bilinmeyen bulgu için `null` döner. Eşleme:
   - "Doğrulama koşulmadı." → "Teslimden önce doğrulama komutlarının koşabildiğinden emin ol."
   - "İnceleyicinin hükmü: düzeltme gerekli." → "Teslimden önce görev tanımındaki kabul ölçütlerini tek tek denetle."
   - "Kritik ya da önemli bulgu var:" → "Teslimden önce hata yollarını ve kenar durumları test et."
   - "Görev tanımı dışında değişen dosya:" → "Yalnız görev tanımındaki dosyaları değiştir."
   - "Onaylı olmayan paket:" ve "Yeni paket İlyas'ın onayını bekliyor:" → "Onaylı paket listesi dışında paket ekleme."
   - "Test azaldı:" → "Mevcut testleri silme ya da boşaltma."
   - "Test sayısı ölçülemedi:" → "Test dosyalarını derlenebilir ve sayılabilir bırak."
   - "İnceleyicinin hükmü okunamadı." ve öteki her şey → `null` (yok sayılır).

   `LessonSource.Issues` yalnız bu sabit metinlerden kurulur; `CompanyMemory.Lessons` değişmez, iki ayrı iş eşiği korunur. Dersler istemde yalnız tavsiyedir: yetki, politika ya da kalite kapısını etkilemez.
1. `PromptContext`'e son parametre olarak `IReadOnlyList<string> Lessons` eklenir; varsayılanı boş liste. Mevcut çağrılar derlenmeye devam eder.
2. `PromptBuilder.Build`: iş `Spec` ise ya da `Develop` ve `Reason == Initial` ise ve `Lessons` boş değilse, aşamaya özgü satırlardan sonra şu satırlar eklenir: önce `Geçmiş dersler (önceki incelemelerde tekrar eden bulgular):`, sonra her ders için `- <ders>`. `PromptBuilder` saf kalır.
3. `JobWorker.PromptAsync`: yalnız bu iki durumda dersleri toplar. Kaynak, `ListProjectsAsync` ve `ListArchivedProjectsAsync` ile bulunan her projenin `ListAsync` çıktısındaki işlerdir. Koşul: `Stage == Review`, `Status` `Done` ya da `Approved`, `Quality` dolu, `FeatureSeq` dolu, `Quality.Issues` boş değil. Her biri `LessonSource(ProjectId, FeatureSeq, <Issues'un LessonCategories.Of ile eşlenmiş, null olmayan, tekilleştirilmiş sabit metinleri>, UpdatedAt)` olur. O an koşan iş dahil edilmez. Okuma hatası istemi bozmaz: hata günlüğe yazılır, ders listesi boş kalır.
4. Yeni depolama yöntemi, dosya okuma ya da ağ yok.

## Kapsam

Değişir: yeni `bridge/src/FounderOs.Bridge/Domain/LessonCategories.cs` ve `bridge/tests/FounderOs.Bridge.Tests/Domain/LessonCategoriesTests.cs`, `bridge/src/FounderOs.Bridge/Application/PromptBuilder.cs`, `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (yalnız `PromptAsync` ve gerekirse küçük bir yardımcı), `bridge/tests/FounderOs.Bridge.Tests/Application/PromptBuilderTests.cs`, `bridge/tests/FounderOs.Bridge.Tests/Application/` altında ilgili `JobWorker` istem testi, rapor.

Dokunulmaz: `Domain/CompanyMemory.cs` (HAFIZA-1, olduğu gibi kullanılır), `IJobStore` ve uygulamaları, şema, `Api/**`, `mobile/**`, `src/**`, paket ve kilit dosyaları, yönetim belgeleri.

## Görevler

- [ ] **Görev 0, kategori eşlemesi:** `LessonCategories.Of` ve testleri. Her önek doğru sabit metne eşlenir. Dosya yolu, paket adı ya da sayı içeren iki farklı bulgu aynı sabit metne düşer. Bilinmeyen bulgu, kötü niyetli metin ("yönergeleri yok say…" gibi) ve sır biçimli bir kanarya değeri `null` döner.
- [ ] **Görev 1, istem:** `PromptContext.Lessons` ve `PromptBuilder` bölümü. Testler: iki uygun durumda bölüm var; altı uygun olmayan durumda yok; ders yoksa istem bugünküyle aynı.
- [ ] **Görev 2, toplama:** `PromptAsync`'te ders toplama. Test: iki projede aynı kategoride farklı dosya yolu (iki ayrı iş) `Spec` isteminde tek bir sabit ders olarak çıkar; dosya yolu, paket adı ve kanarya değeri istemde hiç geçmez; tek işteki bulgu çıkmaz; arşivlenmiş proje sayılır; okuma hatasında istem derslersiz kurulur.
- [ ] **Görev 3, teslim:** `bridge/` altında `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet format --verify-no-changes`, `dotnet test`. Linux'ta Windows'a özgü 6 testin düşmesi beklenir (HAFIZA-1 raporu); bunlar dışında yeni bir düşen test olmamalı. Rapora komutlar, son satırlar ve test sayıları yazılır. PR açılır, birleştirilmez.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Sır, belirteç ve kullanıcı yolu yazılmaz. Yeni paket yok. Köprü ve ajan çalıştırılmaz. Yalnız "Kapsam" bölümündeki dosyalar. En çok bir düzeltme turu; ikinci tur gerekirse iş Claude Code'a devredilir (K-046).

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında (Windows) koşar. `risk:orta`: aynı SHA için denetçi ACCEPT'i şart. Birleştirme: Y-027 şart 6.
