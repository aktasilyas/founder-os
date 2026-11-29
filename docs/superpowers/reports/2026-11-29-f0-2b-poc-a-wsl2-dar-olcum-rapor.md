# F0-2b / PoC-A — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum.md` (r2). Issue: #16. Yetki: Y-022. Dal: `is/16-f0-2b-poc-a`. Ölçüm belgesi: `bridge/spike/F0-2b-PoC-A.md`.

## Durum

Sürüyor (plan r3) — Görev 2 bitti (dinleyiciler D6 sonrasına alındı); sıradaki Görev 3, D6.

## Kaldığı yer

- Son biten: Görev 2 (indirme, iki içe aktarma, `ajan`, D `wsl.conf`, kanaryalar).
- Sıradaki: Görev 3 — D6 (iki dağıtımda), sonra dinleyiciler, K ve D ölçümleri.
- Yarım kalan: yok.

## Ölçüm

- Başlangıç: 29 Kasım 2026.
- Kurucu "evet" sayısı (kritik işlemler): 3 (indirme, K içe aktarma, D içe aktarma).

## Plandan sapmalar

- r2 ön koşul 3'te durdu; r3 (K-038) ile sürdürüldü. Güncel `main` dala birleştirildi (`ccb9068`).
- İki dağıtımda `ajan`'ın parolası da kilitlendi (`passwd -l ajan`); plan yalnız `root` için yazıyor. Etkisi: `su` denemeleri etkileşimsiz kalır; ayrıcalık eklemez.
- Dinleyicilerin kurulumu Görev 2'den D6 sonrasına alındı (denetçinin r3 bağlayıcı notu: dinleyiciler ve öteki ölçümler D6'dan sonra).

## Sorunlar

- Çözüldü: r2 ön koşul 3 (belirteç adları) — r3 temiz kabukla.
- Çözüldü: D `wsl.conf` ilk denemede bozuk yazıldı (`printf` içindeki `\n` kaçışları PowerShell → `wsl.exe` aktarımında düştü; dosya tek satır, ayar etkisiz). Ters eğik çizgisiz `echo` satırlarıyla yeniden yazıldı; doğrulandı.
- Çözüldü: temiz kabukta `Remove-Item Env:<ad>` üç adı bulamadı ("Cannot find path 'Env:\GIT_ASKPASS' because it does not exist"); denetim güvenli tarafta durdu, `wsl` çağrılmadı. `[Environment]::SetEnvironmentVariable(<ad>, $null, 'Process')` ile geçti.

## Ertelenen bulgular

- R1 (planda ertelendi): `root` ile elle bağlama ölçülmedi; belgelenmiş davranış olarak yazıldı.

## İlyas'tan beklenen

- Her kritik işlem için ayrı "evet": indirme, `FOS-POCA-K` ve `FOS-POCA-D` için `--import`, sonda iki `--unregister` ve deney kökünün silinmesi.

## Mimara sorular

Yok (r2 soruları r3 ile yanıtlandı).
