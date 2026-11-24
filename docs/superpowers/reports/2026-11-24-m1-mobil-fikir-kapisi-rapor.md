# M1 mobil fikir kapısı — rapor

## Durum
sürüyor

## Kaldığı yer
Görev 1 bitti (commit: "chore(mobile): scaffold flutter app with fonts, l10n and rules audit"), sıradaki Görev 2. Yarım kalan iş yok.

Görev 1 çıktıları: `mobile/` iskeleti (paket `founder_os`, kimlik `com.aktasilyas.founder_os`), gömülü Plus Jakarta Sans, l10n (`lib/l10n/` altında üretilen dosyalar commit edildi), `mobile/AGENTS.md` (KURALLAR.md kopyası), `mobile/tool/audit.sh`, duman testi.

Çözülen sürümler: `flutter_riverpod 3.5.0`, `go_router 18.1.4`, `intl 0.20.3`, `meta 1.19.0`, `collection 1.19.1`, `flutter_localizations` (SDK), dev: `flutter_lints 6.0.0`.

Yazı tipi: Plus Jakarta Sans statik TTF, kaynak `https://github.com/tokotype/PlusJakartaSans` (`master`, `fonts/ttf/`), lisans `OFL.txt` aynı depodan. Değişken yazı tipi kullanılmadı.

| Dosya | SHA-256 |
|---|---|
| PlusJakartaSans-Regular.ttf | bd6276d4060e3b1ebc45047469e0bb86b08f301ba681cdf1ceb6245ea10478d2 |
| PlusJakartaSans-Medium.ttf | c77bab757d7402ec6d9341d5f7ddaafb2474e17026792697ba4624c7dc89caf7 |
| PlusJakartaSans-SemiBold.ttf | 65dbcedb6596a41c30869729eb31cb57d1f5edfe365684314bba8a1994eaa4cb |
| PlusJakartaSans-Bold.ttf | 5f5342ef76862b5b5365d1dff1a667629dfa484e388dd602552f647219c3870f |

## Plandan sapmalar
- `flutter create` varsayılan olarak `environment.sdk: ^3.13.5` yazdı; plana göre `^3.13.0` yapıldı, `environment.flutter: ">=3.47.0"` eklendi.
- `flutter create` bir `test/widget_test.dart` üretmedi (`--empty`); ek işlem yok. `pubspec.yaml` `description` satırı sadeleştirildi.
- l10n çıktısı `lib/l10n/` altına yazılıyor (`l10n.yaml` içinde `output-dir` verilmediği için `arb-dir` kullanılıyor); `synthetic-package` yok, içe aktarma `package:founder_os/l10n/app_localizations.dart`.
- `tool/audit.sh`: henüz var olmayan katman klasörleri (`lib/domain` vb.) atlanır, hata vermez. Kural adı `[§…]` önekiyle yazılır.
- Ana manifestte `INTERNET` yok; `debug` ve `profile` manifestlerinde Flutter'ın eklediği izin duruyor (KURALLAR §14.1 ile uyumlu).

## Sorunlar
- Çözüldü: `audit.sh` ilk yazımda bulguyu yazdırıyor ama 0 ile çıkıyordu (boru hattı alt kabuğunda `found` kayboluyordu). `shopt -s lastpipe` ile düzeltildi; kırmızı/yeşil yeniden doğrulandı (geçici `lib/domain/_deneme.dart` ile 1, silince 0).
- Önlem: `mobile/.gitattributes` ile `*.sh` LF'e sabitlendi (Windows autocrlf `audit.sh`'yi bozmasın).
- Açık sorun yok.

## Ertelenen bulgular
- `flutter pub get` 3 paketin (`material_color_utilities`, `test_api`, `vector_math`) daha yeni sürümü olduğunu bildiriyor; SDK'ya sabitli geçişli bağımlılıklar, işlem gerekmiyor.

## İlyas'tan beklenen
Yok.

## Mimara sorular
Yok.
