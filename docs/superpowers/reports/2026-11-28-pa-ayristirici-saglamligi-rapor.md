# P-A: köprü belge ayrıştırıcılarının sağlamlığı — rapor

Plan: `docs/superpowers/plans/2026-11-28-pa-ayristirici-saglamligi.md` · Issue #58 · Dal `is/58-pa-ayristirici` · Uygulayan: Claude Code (Sonnet 5.5), CTO başlattı (Y-011, Y-016).

## Durum

Sürüyor. Başlangıç 22:40 (UTC+3).

## Kaldığı yer

- Başlangıç: `6bb03fd` (`origin/main`). Kapılar tuttu: plan blob `de93b9d`, onaylanan commit `551301f` `main`'in atası, `bridge/src` ve `bridge/tests` tabanı değişmemiş, ağaç temiz.
- Son biten: Görev 1. Sıradaki: Görev 2.

## Görevler

### Görev 1: çit kuralı `Markdown`'a

- `Markdown.Fences(IReadOnlyList<string>)`: her satır için çit içi bilgisi ve metin biterken çitin açık kalıp kalmadığı. Açılış ve kapanış satırları çit içi. Kural `TaskDocument`'teki ile aynı (karakter, uzunluk, kapanışta yalnız boşluk); satır sonundaki `\r` kapanışta `Trim` ile düşer.
- `TaskDocument.Extract` kendi çit işlevleri yerine `Markdown.Fences` kullanır; satırları yine yalnız `\n`'den böler (konumlar korunur). `TaskDocumentTests` değiştirilmeden geçti.
- `MarkdownTests`: üç ters tırnak; dört içinde üç; `~~~` (ters tırnakla kapanmaz); bilgi dizili açılış ve bilgi dizili satırın kapatmaması; kapanmamış çit; CRLF ve baştaki boşluk; iki ters tırnak çit değildir (7 test).
- Kırmızı: yardımcı yokken derleme hatası (`'Markdown' bir 'Fences' tanımı içermiyor`).
- Denetimler: format 0, `build -warnaserror` 0 uyarı 0 hata, `dotnet test` 863/863 (önce 856).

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
