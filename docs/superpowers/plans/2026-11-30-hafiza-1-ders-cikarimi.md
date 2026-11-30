# HAFIZA-1: şirket hafızası çekirdeği, geçmiş incelemelerden ders çıkarımı (saf alan)

Sınıf: `risk:dusuk`. Yetki: `YETKILER.md` Y-026 (Codex Cloud, tek iş). Karar: K-044 sıra 3, K-045. Uygulayan: **Codex (Codex Cloud)**, tek görev. Dal: `is/<no>-hafiza-1` (Codex'in açtığı PR dalı). Rapor: `docs/superpowers/reports/2026-11-30-hafiza-1-ders-cikarimi-rapor.md`, PR içinde. Codex issue'ya yazmaz; issue satırlarını mimar yazar.

## Beş satır

- **Sonuç:** Köprüde saf bir fonksiyon. Önceki işlerin kalite bulgularından (`QualityVerdict.Issues`) en sık tekrar eden en çok 5 sorunu "ders" olarak çıkarır. Bağlantı yok; HAFIZA-2 bunu mimarın ve geliştiricinin istemine bağlar.
- **Neden:** K-044 sıra 3 (şirket hafızası, mevcut depolama ile). Aynı inceleme bulgusu projeden projeye tekrar ediyor; ekip öğrenmiyor. İlk adım, bağlamadan önce kuralı testle sabitlemek.
- **En küçük kanıt:** Yeni test dosyası yeşil, öteki testler değişmedi, `dotnet build -warnaserror` sıfır uyarı.
- **Maliyet:** Codex'te tek görev, tahmin 20–40 dk. Kurucu yükü: Codex Cloud ortamının bir kez kurulması (K-045).
- **Dur:** Ortamda .NET 10 SDK kurulamazsa testleri koşmadan kodu ve testleri yaz, raporda "testler koşulmadı" de. Testleri mimar kendi kopyasında koşar. Bu durum da ölçümdür.

## Sözleşme

Yeni dosya `bridge/src/FounderOs.Bridge/Domain/CompanyMemory.cs`, isim alanı `FounderOs.Bridge.Domain`:

```csharp
public sealed record LessonSource(string ProjectId, int FeatureSeq, IReadOnlyList<string> Issues, DateTimeOffset At);

public static class CompanyMemory
{
    public const int MaxLessons = 5;
    public const int MaxLessonLength = 200;
    public const int MinOccurrences = 2;
    public static IReadOnlyList<string> Lessons(IEnumerable<LessonSource> sources);
}
```

Kurallar:
1. Bir bulgunun anahtarı: baştaki ve sondaki boşluk kırpılır, iç boşluklar teke indirilir, `ToUpperInvariant` ile karşılaştırılır. Boş bulgu yok sayılır.
2. Sayım, ayrı (`ProjectId`, `FeatureSeq`) çiftleri üzerinden yapılır: aynı işte iki kez geçen bulgu bir sayılır.
3. Yalnız en az `MinOccurrences` ayrı işte geçen bulgular ders olur.
4. Sıra: sayı azalan, sonra en son görülme (`At`) azalan, sonra anahtar (ordinal) artan. Sonuç belirlenimci olur.
5. Metin, bulgunun en son görüldüğü işteki kırpılmış hâlidir. `MaxLessonLength`'ten uzunsa ilk 199 karakter ve "…" olur.
6. En çok `MaxLessons` ders döner; girdi boşsa boş liste. Saat, dosya ve ağ yok; `new Date`/`DateTime.Now` yok.

## Kapsam

Değişir: yalnız `bridge/src/FounderOs.Bridge/Domain/CompanyMemory.cs` (yeni), `bridge/tests/FounderOs.Bridge.Tests/Domain/CompanyMemoryTests.cs` (yeni, xUnit, mevcut `FixBudgetTests` düzeni), rapor dosyası.

Dokunulmaz: başka her dosya; özellikle `PromptBuilder.cs`, `PipelineService.cs`, `Api/**` (MA-1 o dosyalarda çalışıyor), paket ve kilit dosyaları, `nuget.config`, `global.json`, `.github/**`, `.agents/**`, `.claude/**`, yönetim belgeleri.

## Görevler

- [ ] **Görev 1, ortam:** `dotnet --version`. 10.0.x değilse kurulum betiğiyle .NET 10 SDK kurulmaya çalışılır. Sonuç rapora yazılır.
- [ ] **Görev 2, testler önce:** kurallar 1–6 için testler. En az şu durumlar: boş girdi, tek işte iki kez geçen bulgu, üç işte geçen bulgu, boşluk ve büyük-küçük harf farkı, eşit sayıda sıralama, uzun metnin kesilmesi, 5'ten fazla aday.
- [ ] **Görev 3, fonksiyon:** `CompanyMemory.Lessons`; testler yeşil.
- [ ] **Görev 4, teslim:** ortam izin veriyorsa `bridge/` altında `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet test`. Rapora komutlar, çıktının son satırı ve test sayısı yazılır. PR açılır, birleştirilmez.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Sır, belirteç ve kullanıcı yolu yazılmaz. Yeni paket yok. Köprü, ajan ve ağ çağrısı yok (paket geri yüklemesi dışında). Yalnız bu iki kod dosyası ve rapor. En çok bir düzeltme turu; ikinci tur gerekirse iş Claude Code'a devredilir (K-045).

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar, sözleşmeye ve kapsama uyumu doğrular. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme: Y-026 şart 5.
