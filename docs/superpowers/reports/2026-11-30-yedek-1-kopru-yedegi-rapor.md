# YEDEK-1 uygulama raporu

## Durum

Sürüyor. [Issue #156](https://github.com/aktasilyas/founder-os/issues/156) · [Onaylı plan](https://github.com/aktasilyas/founder-os/blob/0ac4588d00ad54c97dad1c39522fd53a0cf335ca/docs/superpowers/plans/2026-11-30-yedek-1-kopru-yedegi.md)

## Kaldığı yer

Görev 1 tamamlandı (`feat(bridge): add verified sqlite backup and restore`). Görev 2'de komut satırı, taze v6 şeması ve README hazırlanacak.

Başlangıç Linux testi `1d3cb2e` tabanında 1.158 geçti, 3 atlandı, 0 başarısız (1.161 toplam). Görev 1 sonunda 1.193 geçti, 3 atlandı, 0 başarısız (1.196 toplam). Testler uygulamadan önce yazıldı.

## Plandan sapmalar

- Dolu v5 için mevcut `MigrationTests` düzeni ortak kullanıldı. `bridge-v4.db` sentetik kopyasına v5'in iki hedef satırı ve şeması eklenip `user_version=5` yazılıyor. Denetçinin teslim notu uyarınca yeni ikili fikstür gerekmedi.
- Windows'ta yayın `File.Move(..., overwrite: false)` ile yapılır. Linux izinde .NET'in önce varlık denetimi, sonra üzerine yazabilen `rename` çağrısı yapabildiği görüldü. Linux'ta aynı klasör içinde `renameat2(RENAME_NOREPLACE)` kullanılır.
- Linux'ta üst dizin için symlink testi çalıştı ve `ReparsePoint` ile kaynak ve hedef reddi doğrulandı. Aynı testin junction dalı Windows'a özel ve Windows koşusunda çalışır.

## Sorunlar

- NuGet önbelleğinin varsayılan konumu yazma korumalıydı (`NU1900`, `NU1905`). HTTP önbelleği çalışma alanı dışındaki geçici yazılabilir dizine yönlendirildi ve kilitli restore yeniden çalıştı.
- SQLite çevrimiçi kopyası kaynak WAL kipini taşıyabiliyor. Geçici çıktı ayrı bağlantıda DELETE kipine geçirilip salt okunur doğrulandı. Geri yüklemede geçiş WAL'ı, ilgili depo havuzu kapandıktan sonra `wal_checkpoint(TRUNCATE)` ile ana dosyaya alındı. Meşgul checkpoint testi yayını durdurdu.
- Güvence, kurucunun güvendiği ve dış yazana kapalı klasör ile aynı protokoldeki çağrıları kapsar. Son kontrolde dış yan dosya veya değişmiş hedef görülürse hata döner. Geri alırken açık tutulan dosya kimliği, boyut ve son yazma zamanı eşleşir. Dış yazanın yarışına karşı mutlak güvence yoktur.

## Ertelenen bulgular

Canlı veritabanı, kurucunun yedeği ve telefonla doğrulama ayrı kurucu kararına bağlı.

## İlyas'tan beklenen

Uygulama tesliminden sonra mimarın Windows koşusu ve aynı uygulama SHA'sı için denetçi ACCEPT'i beklenir.

## Mimara sorular

Açık soru yok.
