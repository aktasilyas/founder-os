# RADAR-2a uygulama raporu

## Durum

Sürüyor.

## Kaldığı yer

Görev 1 bu commit'te tamamlandı. Görev 2 API sözleşme testleriyle başlayacak.

## Doğrulama

- Başlangıç (`46e2560`, Linux): 1124 geçti, 3 atlandı, 0 başarısız (1127 toplam).
- Görev 1, uygulamadan önce: göç testlerinde 9 başarısızlık (`Expected: 6`, `Actual: 5`), 18 geçiş. Depo testleri yeni parametre ve özellik eklenmeden önce `CS1739` ve `CS1061` ile derlenmedi.
- Görev 1, uygulamadan sonra: derleme ve biçim denetimi geçti. Tam pakette 1127 geçti, 3 atlandı, 0 başarısız (1130 toplam).
- v5 göç testi, projeleri, işleri, olayları, yol haritasını ve hedefleri göç öncesi ve sonrasında karşılaştırır. Yeni sütun mevcut projelerde `NULL` kalır. `foreign_key_check` temizdir.

## Plandan sapmalar

Taze veritabanı gömülü v5 başlangıç şemasını kurar ve aynı transaction içinde `V5ToV6` ile v6'yı tamamlar. Sütun tanımı `Migrations.cs` içindedir.

## Sorunlar

SDK PATH'e eklenince `dotnet: command not found` giderildi. Geri yüklemedeki `NU1900` (`Read-only file system`) ve `NU1905` uyarıları, NuGet HTTP önbelleği için geçici yazılabilir bir dizin kullanılıp `dotnet restore --locked-mode --force` ile geri yükleme yenilenince giderildi.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
