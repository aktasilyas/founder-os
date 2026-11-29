# F0-2b / PoC-A — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum.md` (r2). Issue: #16. Yetki: Y-022. Dal: `is/16-f0-2b-poc-a`. Ölçüm belgesi: `bridge/spike/F0-2b-PoC-A.md`.

## Durum

Sürüyor (plan r3) — Görev 1 bitti; Görev 2 (kurulum) kurucunun indirme onayını bekliyor.

## Kaldığı yer

- Son biten: Görev 1 (ön koşullar r3, "önce" kaydı, `wsl --help` biçimleri, imaj kaynağı ve özeti).
- Sıradaki: Görev 2 — indirme (kritik işlem, kurucu "evet"), özet doğrulama, iki `--import`.
- Yarım kalan: yok.

## Ölçüm

- Başlangıç: 29 Kasım 2026.
- Kurucu "evet" sayısı (kritik işlemler): 0.

## Plandan sapmalar

- r2 ön koşul 3'te durdu; r3 (K-038) ile sürdürüldü. Güncel `main` dala birleştirildi (`ccb9068`).

## Sorunlar

- Çözüldü: r2 ön koşul 3 (belirteç adları) — r3 temiz kabukla.
- Çözüldü: temiz kabukta `Remove-Item Env:<ad>` üç adı bulamadı ("Cannot find path 'Env:\GIT_ASKPASS' because it does not exist"); denetim güvenli tarafta durdu, `wsl` çağrılmadı. `[Environment]::SetEnvironmentVariable(<ad>, $null, 'Process')` ile geçti.

## Ertelenen bulgular

- R1 (planda ertelendi): `root` ile elle bağlama ölçülmedi; belgelenmiş davranış olarak yazıldı.

## İlyas'tan beklenen

- Her kritik işlem için ayrı "evet": indirme, `FOS-POCA-K` ve `FOS-POCA-D` için `--import`, sonda iki `--unregister` ve deney kökünün silinmesi.

## Mimara sorular

Yok (r2 soruları r3 ile yanıtlandı).
