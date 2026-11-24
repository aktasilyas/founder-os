# M1 mobil fikir kapısı — rapor

## Durum
sürüyor

## Kaldığı yer
Görev 5 bitti (feat(mobile-ui): theme, l10n strings and shared components), sıradaki Görev 6. Yarım kalan iş yok.

Görev 5 çıktıları: `mobile/lib/presentation/theme/` (renk, yazı, ölçü, hareket, tema), `mobile/lib/presentation/common/` (durum etiketi, düğmeler, önem noktaları ve seçici, bilgi satırı, ihlal metinleri, kural ve gerekçe sayfası, tarih biçimi), 101 anahtarlı `app_tr.arb`, `test/flutter_test_config.dart` (tarih verisi ve gömülü yazı aileleri), `test/support/pump_app.dart`. Çözülen sürüm: `flutter_lucide 1.78.0` (MIT, yazı tipi olarak gömülü).

Görev 4 çıktıları: `mobile/lib/domain/ideas/` (idea, idea_errors, idea_repository), `mobile/lib/data/ideas/drift_idea_repository.dart`, `mobile/test/data/ideas/idea_repository_test.dart` (web'in dokuz durumu aynı adlarla + çift dokunma, watchLists, olay payload'ları = 12 durum). Çözülen sürüm: `uuid 4.6.0` (önceden geçişliydi, doğrudan bağımlılık oldu).

Görev 3 çıktıları: `mobile/lib/data/db/` (converters, schema.drift, app_database + üretilen .g.dart, open_database), `mobile/test/support/` (fixed_clock, test_database), `mobile/test/data/db/schema_test.dart` (11 durum). Çözülen sürümler: `drift 2.35.4`, `drift_flutter 0.3.1`, `sqlite3 3.9.2` (geçişli), `sqlite3_flutter_libs 0.6.0+eol` (geçişli), dev: `drift_dev 2.35.3`, `build_runner 2.17.1`. Windows testinde sqlite ek DLL gerektirmedi.

Görev 2 çıktıları: `mobile/lib/domain/common/clock.dart`, `mobile/lib/domain/ideas/` (limits, idea_status, violation, gate, idea_rules) ve `mobile/test/domain/ideas/idea_rules_test.dart` (30 durum). Yeni paket yok.

Görev 1: "chore(mobile): scaffold flutter app with fonts, l10n and rules audit".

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

- `tool/audit.sh` §3.1: `grep -rn "DateTime.now()"` regex olduğu için `Clock.now()` arayüzündeki `DateTime now();` satırını yanlış yakaladı (`.` herhangi bir karakter). `grep -rnF` (sabit metin) yapıldı; gerçek `DateTime.now()` çağrıları yine yakalanır.
- `AppDatabase` saati `clock` adlı açık alan olarak tutar (özel `_clock` yerine; `prefer_initializing_formals` lint kuralı için).
- `build_runner` `--delete-conflicting-outputs` bayrağını artık yok sayıyor (uyarı verir, sorun değil).
- `lib/domain` içi içe aktarmalar `package:founder_os/...` biçiminde (`always_use_package_imports` lint kuralı).
- Görev 4: `DriftIdeaRepository` `userId` ve `clock` adlı parametreleri özel alanlara doğrudan bağlar (`required this._userId`, Dart'ın özel adlı parametre özelliği; çağıran yine `userId:` yazar). `prefer_initializing_formals` lint kuralı için.
- Görev 4: Listeler (`lists`, `watchLists`) sahibin bütün fikirlerini tek sorguyla okur, bölümlere ayırma ve sıralama Dart'ta kararlı sıralamayla (`mergeSort`) yapılır; tek akış izlenebilsin diye. Sıra kuralları brif ile aynı.
- Görev 4: Web'de `find` ve kural denetimi transaction dışındaydı; mobilde okuma dahil her şey tek `db.transaction` içinde (brif gereği). Drift transaction'ları sıraya koyduğu için çift dokunmada ikinci çağrı güncel durumu (`researching`) okur ve `InvalidTransitionError` alır; `StaleStateError` yalnızca okuma ile yazma arasında durum yine de değişirse atılır (testte tetiklenmiyor).
- Görev 4: `setImportance` da tek transaction'da ve aynı durum korumalı UPDATE ile yazar (durum değiştirmez; korumanın zararı yok).
- Görev 5: `tool/audit.sh` §9.2 `Colors\.` deseni `AppColors.of(context)` satırlarını da yakalıyordu (alt dize eşleşmesi); `Colors\.` yapıldı. Gerçek `Colors.red` yine yakalanıyor (geçici dosyayla doğrulandı).
- Görev 5: `showReasonSheet` ayrı dosya olmadan `rule_sheet.dart` içinde; iki sayfa aynı `_GateSheet` gövdesini kullanır. `pump_app.dart` `Override` türünü `flutter_riverpod/misc.dart` içinden alır (Riverpod 3'te ana kütüphane dışa aktarmıyor).
- Görev 5: ARB `app_tr.arb` bir betikle üretildi (101 anahtar, her birine `@` açıklaması); `evImportance` ve `importanceSemantics` ICU `select` kullanır. `staleIdea` brif gereği web'deki "Sayfayı yenile" eki olmadan.

## Sorunlar
- Çözüldü: `audit.sh` ilk yazımda bulguyu yazdırıyor ama 0 ile çıkıyordu (boru hattı alt kabuğunda `found` kayboluyordu). `shopt -s lastpipe` ile düzeltildi; kırmızı/yeşil yeniden doğrulandı (geçici `lib/domain/_deneme.dart` ile 1, silince 0).
- Önlem: `mobile/.gitattributes` ile `*.sh` LF'e sabitlendi (Windows autocrlf `audit.sh`'yi bozmasın).
- Köke ait `.gitignore` `data/` kuralı `mobile/lib/data` ve `mobile/test/data` klasörlerini yok sayıyordu; `/data/` (yalnız kök) yapıldı.
- Açık sorun yok.

## Ertelenen bulgular
- `flutter pub get` 3 paketin (`material_color_utilities`, `test_api`, `vector_math`) daha yeni sürümü olduğunu bildiriyor; SDK'ya sabitli geçişli bağımlılıklar, işlem gerekmiyor.

## İlyas'tan beklenen
Yok.

## Mimara sorular
Yok.
