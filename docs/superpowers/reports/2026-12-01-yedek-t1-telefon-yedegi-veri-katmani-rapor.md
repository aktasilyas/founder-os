# YEDEK-T1 (R3) — uygulama raporu

Plan: `docs/superpowers/plans/2026-12-01-yedek-t1-telefon-yedegi-veri-katmani.md` (R3, blob `6957ad2`). Issue #201. Dal `is/201-yedek-t1`; R2 tabanı `main@a6f42ad`, R3 için `origin/main@24ca390` dala merge edildi (`3215049`). Taslak PR #230.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten: Görev 2: dosya denetimi (`backup_checker.dart`), şema parmak izi ve kabul kümesi (`schema_fingerprint.dart`, SHA-256 `sha256.dart`), koruma testi Y14; Y4–Y8 (yol), Y13. Görev 1: `6c2c9ef`.
- Sıradaki: Görev 3 (yedek alma ve geri yükleme akışları).
- Yarım iş yok.

## Görev 1 kanıtı (R3 dur koşulu)

`mobile/test/data/backup/backup_file_ops_test.dart`, Windows, Dart 3.13.5, gerçek geçici dizin:

| Özellik | Test | Sonuç |
|---|---|---|
| (a) `Directory.createTemp` | Kökte `yedek_` önekli 20 dolu klasör varken 100 çağrı: 100 ayrı, boş, kökün çocuğu; öncekilerin hiçbiri dönmedi, içerikleri aynı | Geçti |
| (b) `File.create(exclusive: true)` | Var olan adda `FileSystemException`, baytlar aynı; yeni adda boş dosya | Geçti |
| (c) `VACUUM INTO` | 4096 baytlık dolu dosyaya hata, baytlar aynı; yeni ada geçerli SQLite başlığı | Geçti |

Ek: akışla yazma (`writeOnlyAppend`, kırpmaz) baytları aynen taşır, boş olmayan hedefe yazmaz. Y15'in kaynak taraması: `lib/data/backup/**` içinde `delete`, `rename`, `copy`, `writeAs*`, `openWrite`, `createSync`, `FileMode.write/append` yok; her `.create(` `exclusive: true` taşır. Y3 ve Y15'in akış düzeyindeki vakaları Görev 3'te (yedek ve geri yükleme akışı yazılınca) eklenir.

R2 takılması (tarihçe): `File.rename` var olan adı siliyordu (`af42f20`); R3 taşımayı kaldırdı.

## Görev 2 notları

- Kabul kümesi: her sürümde tek parmak izi. Temiz kurulum (üretilmiş şema ve v5'te uygulamanın kendi kurulumu) ile her eski sürümden gerçek geçiş adımlarıyla varılan şema aynı parmak izini veriyor (SQLite `IF NOT EXISTS`i saklamıyor). Koruma testi geçişin hedef sürüme vardığını `user_version` ile de doğrular.
- SHA-256 elle yazıldı (paket eklemeden); FIPS vektörleri (boş, `abc`, 448 bit, bir milyon `a`) testte.
- Salt okunur açılış: drift `NativeDatabase(enableMigrations: false)` ve kurulumda `PRAGMA query_only = ON`, `PRAGMA trusted_schema = OFF`. `sqlite3` paketine doğrudan bağımlılık eklenmedi (onaylı listede yok), bu yüzden SQLite'ın `SQLITE_OPEN_READONLY` kipi kullanılmadı. Denetlenen dosya her zaman çağrının kendi çalışma klasöründeki kopya ya da `VACUUM INTO` çıktısıdır; kaynak SQLite ile hiç açılmaz.
- Mutasyon (a) yoklaması: ilk Y4 vakaları `integrity_check` atlanınca da başka okumada düşüyordu; yalnız bütünlük denetiminin yakalayacağı "dizin sayfası bozulmuş" vakası eklendi ve mutasyonu kırdığı görüldü.

## Plandan sapmalar

- Y3 ve Y15'in akış vakaları Görev 1 yerine Görev 3'te: akış olmadan sınanamazlar. Görev 1 platform özelliklerini ve kaynak taramasını kapsar.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok (R2'deki üç soru R3 ve 7326038957 ile yanıtlandı).
