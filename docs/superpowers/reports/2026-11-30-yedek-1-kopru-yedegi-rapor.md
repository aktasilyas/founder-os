# YEDEK-1 uygulama raporu

## Durum

Bitti. Mimarın Windows koşusu ve denetçinin uygulama kabulü bekleniyor. [Issue #156](https://github.com/aktasilyas/founder-os/issues/156) · [Onaylı plan](https://github.com/aktasilyas/founder-os/blob/0ac4588d00ad54c97dad1c39522fd53a0cf335ca/docs/superpowers/plans/2026-11-30-yedek-1-kopru-yedegi.md)

## Kaldığı yer

Görev 1 `f7b67e4`, Görev 2 `49f4d56` ile tamamlandı. Görev 3'ün Linux teslim koşusu aynı uygulama SHA'sında (`49f4d5690de1c854e2b5d7dd3fe11d16a7597d23`) geçti. Teslim dalı `is/156-yedek-1`.

## Linux doğrulaması

.NET SDK `10.0.404` ile `bridge/` klasöründe çalıştırıldı.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes` | Geçti |
| `dotnet test FounderOs.Bridge.sln` | 1.206 geçti, 3 atlandı, 0 başarısız (1.209 toplam) |

Başlangıçta `1d3cb2e` tabanında 1.158 geçti, 3 atlandı, 0 başarısız (1.161 toplam). Görev 1 sonunda 1.193 geçti, 3 atlandı, 0 başarısız (1.196 toplam). Testler ilgili uygulama adımından önce yazıldı ve teslimde 48 yeni test vakası geçti.

Üç atlama başlangıçla aynı Windows testleridir. `Job_add_failure_throws_containment_exception`, `Timeout_kills_and_throws` ve `Child_does_not_see_parent_canary_variable`.

## Kabul kanıtı

| Denetim | Sentetik kanıt |
|---|---|
| WAL ve sürüm | Açık v5 yazıcının otomatik checkpoint'i kapalı. WAL doluyken commit edilen proje, iş ve olay yedekte var. Açık transaction satırı yedekte yok. Kaynak ve yedek v5 kalıyor. Depo denemesi ikinci geçici kopyada ve yalnız o kopyanın havuzu kapatılıyor. |
| Atomik yayın ve sahiplik | Yedek ve geri yüklemede dolu hedef, yalnız WAL, yalnız SHM ve aynı yol reddediliyor. Yarışta tek çıktı kalıyor. Yayın öncesi eklenen dış WAL korunuyor ve çağrının çıktısı kaldırılıyor. Kimliği farklı kopya ile dışarıdan değiştirilen çıktı korunuyor. |
| Kimlik | Eksik, bozuk başlıklı, kırpılmış, boş, ilgisiz, v4 ve daha yeni girdiler ayrı sonuçlarla reddediliyor. Eksik, yeniden adlandırılmış veya üretilmiş sütun, eksik veya işlevsiz tetikleyici ve yabancı anahtar ihlali de reddediliyor. Beklenen sütunlar v5 ve v6 şemasına karşı sınanıyor. |
| Tek dosya | v5 ve v6 yedeklerinden geri yüklenen ana dosya temiz bir klasöre tek başına kopyalanıyor. Ham SQLite v6, beş tablonun satırları ve kimlikleri, `source_idea_id`, `foreign_key_check` ve olayların UPDATE/DELETE reddi doğrulanıyor. Yayımlanan hedef daha sonra `SqliteJobStore` ile de açılıyor. |
| Giriş ve şema | `Program.cs` farkında komutlar normal `CreateBuilder(args)` ve `builder.Build()` satırlarından önce ayrılıyor. Sentetik giriş sürecinde boşluklu yollar, 0/1 çıkış kodu, Türkçe tek satır, boş stderr ve bozuk ayarda sırsız çıktı doğrulanıyor. Taze v6 ile v1–v5 geçişleri, v5'in tekrar açılışı ve mevcut şema eşitliği testi geçiyor. |

## Plandan sapmalar

- Dolu v5 için mevcut `MigrationTests` düzeni ortak kullanıldı. `bridge-v4.db` sentetik kopyasına v5'in iki hedef satırı ve şeması eklenip `user_version=5` yazılıyor. Denetçinin teslim notu uyarınca yeni ikili fikstür gerekmedi.
- Windows'ta yayın `File.Move(..., overwrite: false)` ile yapılır. Linux izinde .NET'in önce varlık denetimi, sonra üzerine yazabilen `rename` çağrısı yapabildiği görüldü. Linux'ta aynı klasör içinde `renameat2(RENAME_NOREPLACE)` kullanılır.
- Linux'ta üst dizin için symlink testi çalıştı ve `ReparsePoint` ile kaynak ve hedef reddi doğrulandı. Aynı testin junction dalı Windows'a özel ve Windows koşusunda çalışır.

## Sorunlar

- NuGet önbelleğinin varsayılan konumu yazma korumalıydı (`NU1900`, `NU1905`). HTTP önbelleği geçici, yazılabilir bir dizine yönlendirildi ve kilitli restore yeniden çalıştı.
- SQLite çevrimiçi kopyası kaynak WAL kipini taşıyabiliyor. Geçici çıktı ayrı bağlantıda DELETE kipine geçirilip salt okunur doğrulandı. Geri yüklemede geçiş WAL'ı, ilgili depo havuzu kapandıktan sonra `wal_checkpoint(TRUNCATE)` ile ana dosyaya alındı. Meşgul checkpoint testi yayını durdurdu.
- Güvence, kurucunun güvendiği ve dış yazana kapalı klasör ile aynı protokoldeki çağrıları kapsar. Son kontrolde dış yan dosya veya değişmiş hedef görülürse hata döner. Geri alırken açık tutulan dosya kimliği, boyut ve son yazma zamanı eşleşir. Dış yazanın yarışına karşı mutlak güvence yoktur.

## Ertelenen bulgular

Canlı veritabanı, kurucunun yedeği ve telefonla doğrulama ayrı kurucu kararına bağlı.

## İlyas'tan beklenen

Mimarın kendi kopyasında Windows koşusu ve aynı uygulama SHA'sı için denetçi ACCEPT'i bekleniyor. Bu koşu junction dalını da kapsıyor.

## Mimara sorular

Açık soru yok.
