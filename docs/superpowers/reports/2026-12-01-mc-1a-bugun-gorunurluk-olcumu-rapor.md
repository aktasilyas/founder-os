# MC-1a rapor: Bugün ekranında görünürlük ölçümü

Plan: `docs/superpowers/plans/2026-12-01-mc-1a-bugun-gorunurluk-olcumu.md` (blob `0b898f1`). Issue #202. Dal `is/202-mc-1a`, taban `main@a6f42ad`.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten görev: Görev 1 (G1, G2, P1).
- Sıradaki görev: Görev 2 (G3, G4, G5).
- Yarım iş: yok.

## Ölçüm tablosu

| # | Vaka | Sonuç | Kanıt (test adı) | Eksikse kullanıcıya etkisi |
|---|---|---|---|---|
| G1 | Gerçek durum: `working`, `awaitingDecision`, `failed` | var | `G1 gerçek durum working, awaitingDecision ve failed: …` — üç fazın durum başlığı ayrı (`nowWorking(Geliştirici)`, `officeAwaiting(Şef)`, `officeStuck`) | — |
| G1 | Gerçek durum: `stopped`, `merged` | eksik | `G1 gerçek durum stopped ve merged (bulgu): …` — ikisi de `officeIdle` / `officeIdleHint`; projesiz ekranla aynı; proje adı ekranda yok | Durdurulmuş ya da birleşmiş (bitmiş) proje Bugün'de "Ekip boşta" görünür; bitti mi, durdu mu, hiç proje yok mu ayırt edilmez |
| G2 | Son olay metni | var | `G2 son olay …` — alt yazı odak projenin son araç olayından ("Not Defteri · testleri çalıştırıyor") | — |
| G2 | Son olay zamanı (`lastEventAt`) | eksik | aynı test — `agoText` ("7 dk önce") ekranda yok | Kullanıcı son olayın ne zaman olduğunu görmez; takılmış ama `working` kalmış koşu ile canlı koşu ayırt edilmez |
| P1 | Pozitif kontrol | var | `P1 pozitif kontrol …` — durum satırı, aktif proje kartı, akış açık, uyarı yok | — |

## Plandan sapmalar

Yok.

## Sorunlar

Yok.

## Ertelenen bulgular

- G2 notu: alt yazı yalnız araç (`tool`) olaylarını yansıtır (`latestToolEvent`); son olay `status` ya da `message` ise alt yazı aşama adına düşer. Bu ölçümde ayrıca sınanmadı.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
