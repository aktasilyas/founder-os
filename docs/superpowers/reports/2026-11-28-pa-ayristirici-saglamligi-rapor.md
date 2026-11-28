# P-A: köprü belge ayrıştırıcılarının sağlamlığı — rapor

Plan: `docs/superpowers/plans/2026-11-28-pa-ayristirici-saglamligi.md` · Issue #58 · Dal `is/58-pa-ayristirici` · Uygulayan: Claude Code (Sonnet 5.5), CTO başlattı (Y-011, Y-016).

## Durum

Sürüyor. Başlangıç 22:40 (UTC+3).

## Kaldığı yer

- Başlangıç: `6bb03fd` (`origin/main`). Kapılar tuttu: plan blob `de93b9d`, onaylanan commit `551301f` `main`'in atası, `bridge/src` ve `bridge/tests` tabanı değişmemiş, ağaç temiz.
- Görev 1: `bff8d1a`. Taslak PR #60.
- Son biten: Görev 2. Sıradaki: Görev 3.

## Görevler

### Görev 1: çit kuralı `Markdown`'a

- `Markdown.Fences(IReadOnlyList<string>)`: her satır için çit içi bilgisi ve metin biterken çitin açık kalıp kalmadığı. Açılış ve kapanış satırları çit içi. Kural `TaskDocument`'teki ile aynı (karakter, uzunluk, kapanışta yalnız boşluk); satır sonundaki `\r` kapanışta `Trim` ile düşer.
- `TaskDocument.Extract` kendi çit işlevleri yerine `Markdown.Fences` kullanır; satırları yine yalnız `\n`'den böler (konumlar korunur). `TaskDocumentTests` değiştirilmeden geçti.
- `MarkdownTests`: üç ters tırnak; dört içinde üç; `~~~` (ters tırnakla kapanmaz); bilgi dizili açılış ve bilgi dizili satırın kapatmaması; kapanmamış çit; CRLF ve baştaki boşluk; iki ters tırnak çit değildir (7 test).
- Kırmızı: yardımcı yokken derleme hatası (`'Markdown' bir 'Fences' tanımı içermiyor`).
- Denetimler: format 0, `build -warnaserror` 0 uyarı 0 hata, `dotnet test` 863/863 (önce 856).

### Görev 2: plan ve inceleme ayrıştırıcıları

- `PlanDocuments.Parse`: önce `Markdown.Fences`; kapanmamış çit → "Mimar çıktısında kapanmamış kod çiti var." Bölme noktası çit dışındaki tam `# Yol haritası` satırı; hiç yoksa bugünkü ileti, birden çoksa "Mimar çıktısında birden çok `# Yol haritası` başlığı var." Mimari belge, bölme noktasından önceki çit dışı ilk tam `# Mimari` satırından başlar; yoksa bugünkü gibi bölme noktasından önceki bütün metin. Kapanmamış çit denetimi başlık aramasından önce gelir.
- `ReviewDocuments.Mergeable`: çit içindeki satırlar atlanır; kapanmamış çit sona dek sürdüğü için ondan sonraki hüküm sayılmaz. `BlockingFindings` değişmedi.
- `PlanDocumentTests`: `Preamble_before_the_plan_ends_up_in_the_architecture_document` yerine `Preamble_before_the_plan_is_dropped_from_the_architecture_document` (belge `# Mimari` ile başlar, giriş cümlesi yok). Yeni: çit içinde `# Yol haritası` ve ardından gerçek başlık; başlık yalnız çit içinde (başlık yok hatası); iki gerçek başlık; kapanmamış çit; `# Mimari` olmayan çıktı (eski davranış); çit içindeki `# Mimari` başlangıç sayılmaz. `plan-ornek.md` ve spike örneği testleri değişmeden geçti.
- `ReviewDocumentTests`: planın dört durumu. Mevcut testler değişmeden geçti.
- Kırmızı: 9 test başarısız (iki test eski davranışla zaten geçiyordu: çit dışı "düzeltme gerekli" çelişkide zaten `false`; `# Mimari` olmayan çıktı eski davranışı sabitler).
- Denetimler: format 0, `build -warnaserror` 0 uyarı 0 hata, `dotnet test` 873/873.

## Plandan sapmalar

Yok.

## Sorunlar

Yok.

## Ertelenen bulgular

- `Markdown.Section` kendi, daha gevşek çit kuralını kullanıyor (satır ```` ``` ```` ya da `~~~` ile başlıyorsa aç/kapa; uzunluk ve karakter bakılmaz). Plan kapsamında değiştirilmedi (`BlockingFindings` değişmez kuralı); ileride `Fences`'e bağlanabilir.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
