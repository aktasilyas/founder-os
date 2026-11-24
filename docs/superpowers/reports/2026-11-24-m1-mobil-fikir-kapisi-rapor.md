# M1 mobil fikir kapısı — rapor

## Durum
bitti (İlyas telefonda kabul etti, 24 Kasım)

## Kaldığı yer
M1 bitti; son kod commit'i `fix(mobile): final review fixes for m1`; sıradaki: mimarın M2 planı.

Görev 9 çıktıları: yalnızca bu rapor değişti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` toplam 114 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- `flutter build apk --release` başarılı: `mobile/build/app/outputs/flutter-apk/app-release.apk`, 61157176 bayt (58,3 MB), şablonun hata ayıklama imzasıyla. `android/app/src/main/AndroidManifest.xml` içinde `INTERNET` izni yok. APK commit edilmedi.
- Telefon bağlandı (`adb devices`: CPH2813). `adb install -r mobile/build/app/outputs/flutter-apk/app-release.apk` → Success; paket `com.aktasilyas.founder_os` kurulu, uygulama açılışta çökmedi (logcat'te FATAL yok).

Golden ↔ Figma karşılaştırma tablosu (golden'lar `mobile/test/goldens/`, Figma `docs/flutter/ekranlar/`; ayrıntılı fark satırları yukarıdaki Görev 6-8 tablolarında):

| Ekran | Golden dosyası | Figma ile fark | Karar |
|---|---|---|---|
| A1 Fikirler | `A1.png` | Avatar ve ad yok; "Ajana ver" ve dosya satırı yok (M2); odak kartında tam genişlik "Karar ver"; ilk havuz kartı başlığı iki satıra kırılıyor; örnek başlıklar uzun | bilinçli |
| A2 Yakalama | `A2.png` | Alt sayfa ~40 birim uzun (bilgi satırı iki satır, 48 birim dokunma alanı); önem seçenekleri 48 birim | bilinçli |
| A3 Fikir detayı | `A3.png` | Üst menü (⋯) yok; geri düğmesi ve önem seçenekleri 48 birim; Geçmiş tek satır; bekleme kutusu metni ve ölçüleri küçük farklarla; eylem çubuğu 757 (Figma 752) | bilinçli |
| A3 araştırmada (Figma A5) | `A3-arastirmada.png` | Birincil "Karar ver"; dosya rehberi kartı yok (M2); önem kartı görünür | bilinçli |
| A3 karar (Figma'da yok) | `A3-karar.png` | Kalıptan türetildi (karar kartı, salt okunur); Go'da eylem çubuğu yok; eski günlerde tam tarih | bilinçli |
| A4 Bekleme sayfası | `A4.png` | "K4" etiketi ve başlık "24 saat bekleme" (Figma: etiketsiz, "Bu fikir havuzda yeni"); gövde ve neden metni farklı; sayfa üst kenarı ~381 (Figma ~430); "Gerekçeyle aş" boşken pasif | mimara soru (kural sayfası metinleri); gerekçe düğmesi bilinçli |
| A9 Karar ver | `A9.png` | İdea kartında dosya satırı ve "Aktif proje" satırı yok; "(isteğe bağlı)" eki yok (Go'da alternatif zorunlu); yer tutucu ve başlık metni ARB'den; seçenek yazısı 14/20 | bilinçli |
| A10 Karara bağlananlar | `A10.png` | Tarih "24 Kasım 2026"; Park etiketi iki satıra kırılıyor; "Go · sırada"; süzgeç haplarında 48 birim dokunma alanı | Park etiketi mimara soru; diğerleri bilinçli |
| C1 İlk açılış | `C1.png` | Figma metinleri kullanıldı (ARB değişti); durum çubuğu çizilmez | düzeltildi |
| C2 K1 (araştırmada zaten bir fikir var) | `C2-K1.png` | Başlık, gövde ve neden metni farklı; ilgili öğe kutusu yerine bilgi satırı ve tam genişlik "Araştırmadakine git"; telefon ekranında alt sayfa | mimara soru (metinler); düzen bilinçli |
| C2 K3 (araştırma dosyası yok) | `C2-K3.png` | Başlık ve gövde farklı; "Araştırmaya dön" yok (M2); telefon ekranında alt sayfa | mimara soru (metinler); düzen bilinçli |
| C2 K5 (kanıtsız proje) | `C2-K5.png` | Başlık ve gövde farklı; ilgili proje satırı ve "Projeye git" yok (M3); bileşen düzeyinde, arka plan boş | mimara soru (metinler); düzen bilinçli |

Her ekranda durum çubuğu çizilmez (sistem çizer), 44 birim üst boşluk verilir.

Görev 8 çıktıları: `mobile/lib/presentation/ideas/idea_detail_screen.dart` (A3; geçici ekranın yerine: havuzda, araştırmada, karara bağlanan), `idea_actions.dart` (`startResearchFlow`, `reopenFlow`, `setImportanceFlow`, `ideaActionIssueProvider`), `event_text.dart` (`eventText`, `whenText`, `historyTime`), `widgets/cooldown_box.dart`, `widgets/history_list.dart`, `widgets/decision_card.dart`; `theme/app_metrics.dart`'a `AppIconSize` ve `AppDot`. Testler `test/presentation/ideas/idea_detail_screen_test.dart` (9), `event_text_test.dart` (1, 11 satırlık tablo); golden `A3.png`, `A4.png`, `C2-K1.png`, `C2-K3.png`, `C2-K5.png`, `A3-arastirmada.png`, `A3-karar.png` eklendi, önceki golden'lar değişmedi. Yeni paket yok.

Görev 8 tasarım farkları (golden ↔ `docs/flutter/ekranlar/`, 1× ölçü):

| Ekran | Fark | Neden |
|---|---|---|
| A3 | Üst menü (⋯) yok | Brif: M1'de üst menü yok |
| A3 | Geri düğmesi 48 birim (Figma 40); etiket, başlık ve açıklama 2-4 birim aşağıda | AGENTS §8.1 (A9 ile aynı `ScreenHeader`) |
| A3 | Geçmiş tek satır "Fikir yakalandı" (Figma iki satır: "Fikir yakalandı", "Önem Orta olarak ayarlandı") | Yakalama tek `idea.captured` olayı yazar (önem payload'da). `evCaptured` Figma'ya göre "Fikir yakalandı" yapıldı (düzeltme turu); önem değişimi metni ARB `evImportance` "Önem değişti: …" (brif testi "Önem değişti: yüksek") |
| A3 | Bekleme kutusu 275-342 (Figma 273-338); iç boşluk 16 | En yakın aralık sabiti `AppSpacing.m`; Figma'nın 15'lik dikey boşluğu için sabit yok |
| A3 | Bekleme kutusu alt satırı "Havuza girdi: bugün 20:05" (Figma "Havuza bugün 20:05'te girdi") | TASARIM "Metin farkları". Golden örnek anı yerel duvar saatinden kurulur (24 Kasım 21:05, giriş 20:05); çizilen saatler saat diliminden bağımsız |
| A3 | Önem seçenekleri 48 birim (Figma ~43); önem kartı 3 birim uzun | AGENTS §8.1 |
| A3 | Eylem çubuğu üst kenarı 757 (Figma 752): üst boşluk 16 (Figma 14), alt 24 (Figma 30) | A9 eylem çubuğuyla aynı ölçü (`AppSpacing.m`, `AppSpacing.l`) |
| A4 | Arkada A3 detay (Figma'da A1) | Akış detaydaki "Araştırmaya al" ile açılır; A1'de bu eylem yok. Örnek: yalnızca 1 saatlik havuz fikri (K4 tek başına) |
| A4 | Sayfa üst kenarı ~381 (Figma ~430). Figma: K kod etiketi yok; başlık "Bu fikir havuzda yeni"; gövde tek paragraf "23 saat sonra araştırmaya alınabilir. Bekleme, hevesi gerçek ihtiyaçtan ayırmak için var.". Kod: "K4" etiketi; başlık "24 saat bekleme"; gövde "Bu fikir havuzda yeni. 23 saat sonra araştırmaya alınabilir." (web ile birebir engel metni); ayrı neden satırı "Yeni fikrin heyecanı bir günde geçer; ertesi gün hâlâ istiyorsan araştır." | Görev 5 kural sayfası bileşeni ve ARB metinleri (C2 kalıbı A4'te de); bileşen plan gereği olduğu gibi bırakıldı, karar mimarda (soru aşağıda) |
| A4 | "Gerekçeyle aş" gerekçe boşken pasif (gri); Figma'da bekleme tonunda | AGENTS §4.5: gerekçe boşken pasif |
| C2-K1 | Figma: ilgili öğe kutusu (chevron'lu) ve "Fikre git"; kodda bilgi satırı "Araştırmadaki fikir: …", tam genişlik "Araştırmadakine git", altında Bekle / Gerekçeyle aş | Görev 5 bileşeni; brif `ruleK1Researching`, `ruleGoToResearching` |
| C2-K1 | Figma başlık "Araştırmada zaten bir fikir var", gövde "Aynı anda tek fikir araştırılır. Önce onu karara bağla." Kod başlık "Aynı anda tek araştırma", gövde "Araştırmada zaten bir fikir var. Önce onu karara bağla.", neden satırı "İki fikri aynı anda araştırmak ikisini de yarım bırakır." | Görev 5 ARB; gövde web ile birebir engel metni + ayrı neden cümlesi. Mimara soru aşağıda |
| C2-K3 | Figma başlık "Kabul edilmiş araştırma dosyası yok", gövde "Go kararı araştırmaya dayanır. No-go ve park her zaman serbest." Kod başlık "Go için araştırma dosyası", gövde "Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.", neden "Go kararı bir araştırmaya dayanmalı; yoksa heves karar verir." | Aynı |
| C2-K5 | Figma başlık "Bir projede 8 gündür kanıt yok", gövde "Yeni araştırma başlamadan önce o işi ilerlet ya da dürüstçe duraklat." Kod başlık "Kanıtsız proje", gövde "Aktif bir projede 8 gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.", neden "İlerlemeyen proje varken yeni fikre geçmek ondan kaçmaktır." | Aynı |
| C2-K1, K3, K5 | Golden'da telefon ekranında alt sayfa; Figma panoda tek tek kart | Brif: ekran golden'ı. K5 bileşen düzeyinde (`K5Violation('p1', 8)`), arka plan boş |
| C2-K3 | "Araştırmaya dön" birincil düğmesi yok | Görev 5 bileşeni; M1'de K3'ten dönülecek dosya adımı yok (M2) |
| C2-K5 | İlgili proje satırı ("Not Defteri · Geliştirme") ve "Projeye git" yok | Projeler M3 |
| A3-arastirmada | "Karar ver" tam genişlik birincil (vurgu); A5'te gri ikincil ve üstünde dosya rehberi kartı | TASARIM "Çizilmedi": araştırmadaki fikirde birincil eylem "Karar ver"; dosya kartı M2 |
| A3-arastirmada | Önem kartı görünür (A5'te yok) | Brif: "aynı düzen" (A3) |
| A3-karar | Kalıptan türetildi: üstte karar kartı ("Karar" + karar etiketi + karar tarihi, gerekçe, varsa reddedilen alternatif, yeniden bakma satırı); önem seçici yok; "Havuza geri al" tam genişlik ikincil | TASARIM "Çizilmedi" tablosu; salt okunur |
| A3-karar | Go kararında eylem çubuğu yok | Domain geçişi: geri alma yalnızca No-go ve Park'tan (`_transitions`) |
| A3-karar | Geçmiş zamanı eski günlerde "19 Kasım 2026 12:00" | Bugün/dün dışı için `whenDate(shortDate, clockTime)`; örnek yerel öğleden kurulur |
| Hepsi | Durum çubuğu çizilmez, 44 birim üst boşluk | Görev 6 ile aynı |

Görev 7 çıktıları: `mobile/lib/presentation/ideas/decision_screen.dart` (A9), `decided_ideas_screen.dart` (A10), `widgets/verdict_selector.dart`, `mobile/lib/presentation/common/stale_notice.dart`, `common/screen_header.dart` (A9/A10 ortak üst satır); router `/fikir/:id/karar` ve `/fikirler/karara-baglanan` (ikisi de kök navigator'da, alt gezinmesiz); odak kartında "Karar ver", A1 "Karar" sayacı A10'u açar. Testler `test/presentation/ideas/decision_screen_test.dart` (5), `decided_ideas_screen_test.dart` (4); golden `A9.png`, `A10.png` eklendi, `A1.png` ve `A2.png` yenilendi (odak kartında "Karar ver"; A2'de alt sayfanın arkasında A1 görünür). Yeni paket yok.

Görev 7 tasarım farkları (golden ↔ `docs/flutter/ekranlar/`):

| Ekran | Fark | Neden |
|---|---|---|
| A1 | Odak kartında "Karar ver" tam genişlikte; Figma'da sağ yarıda, solunda "Ajana ver" | "Ajana ver" M2'de; tek düğme boş yarımla bırakılmadı |
| A9 | İdea kartında "Araştırma dosyası kabul edildi" satırı yok | Araştırma dosyası M2'de; M1'de kabul edilmiş dosya yok (K3 her Go'da çıkar) |
| A9 | "Aktif proje 0/2. Go kararıyla proje açılabilir." bilgi satırı yok | Projeler M1 kapsamında değil (K2 ve proje açma sonraki dilim) |
| A9 | Etiket "Reddedilen alternatif", Figma'da "(isteğe bağlı)" eki var | Brif ve depo Go'da alternatifi zorunlu tutuyor (`ValidationError(rejectedAlternative)`, web ile aynı); "isteğe bağlı" yanıltıcı olurdu |
| A9 | Reddedilen alternatif yer tutucusu ARB'deki "Örn. önce yalnızca web sürümü…" (Figma "Örn. önce Fabric bekçisini araştırmak") | Figma metni örnek veriye bağlı; golden'da alan dolu olduğundan görünmüyor |
| A9 | Fikir başlığı "(ücretli paket)" ekiyle iki satır; üst satır ve kart ~10 birim aşağıda | Görev 6 örnek başlığı (A1 ile aynı); geri düğmesi 48 birim (Figma 40), AGENTS §8.1 |
| A9 | Seçenek ve alan metinleri 14/20 (Figma'da seçenek etiketi ~13) | Tema `body` stili; ayrı stil eklenmedi |
| A10 | Tarih "24 Kasım 2026" (Figma "Bugün", "22 Kas") | Brif: `shortDate(decidedAt)` |
| A10 | Park etiketi "Park · 12 Ocak 2027 tarihinde yeniden bak", iki satıra kırılıyor (Figma "Park · 12 Oca'da yeniden bak") | Brif: `revisitOn(utcDate(revisitAt))`; ek (-da/-de) üretimi TASARIM "Metin farkları" gereği kaçınıldı |
| A10 | Go etiketi "Go · sırada" (Figma "Go · projede") | Brif: Go → `queued`; M1'de proje yok |
| A10 | Süzgeç hapları ~36 birim görünür, dokunma alanı 48 | AGENTS §8.1 |
| A9, A10 | Durum çubuğu çizilmez, 44 birim üst boşluk | Görev 6 ile aynı |

Görev 6 çıktıları: `mobile/lib/app/` (system_clock, bootstrap, router, app), `mobile/lib/presentation/common/` (clock_provider, app_bottom_nav), `mobile/lib/presentation/ideas/` (idea_providers, ideas_screen + C1 ilk açılış, capture_sheet, geçici idea_detail_screen, widgets: focus_card, idea_card, counters_row), `mobile/lib/presentation/shell/` (home_shell, not_ready_screen), testler (`ideas_screen_test`, `capture_sheet_test`, `home_shell_test`, `support/app_harness.dart`) ve golden'lar `mobile/test/goldens/A1.png`, `A2.png`, `C1.png` (390 × 844, piksel oranı 2). Yeni paket yok.

Görev 6 tasarım farkları (golden ↔ `docs/flutter/ekranlar/`):

| Ekran | Fark | Neden |
|---|---|---|
| A1 | Avatar yok, selam "Merhaba" | M1'de ad boş (global kısıt) |
| A1 | Odak kartında "Araştırma dosyası bekleniyor" satırı, "Ajana ver" ve "Karar ver" yok; kart daha kısa | Dosya satırı ve "Ajana ver" M2; "Karar ver" Görev 7 |
| A1 | İlk havuz kartı başlığı ("Microsoft Fabric kapasite ve maliyet bekçisi") iki satıra kırılıyor | Metin Figma'dakiyle aynı ve Figma'da tek satıra sığıyor; Flutter aynı yazı tipini yaklaşık %2 daha geniş çiziyor, satır sınırda kırılıyor. Yazı boyutu Figma değerinde bırakıldı |
| A1 | İkinci havuz kartı ve odak kartı başlıkları Figma'dakinden uzun | Brifteki örnek başlıklar "(gizlilik beyanı, rıza, hesap silme)" ve "(ücretli paket)" eklerini taşıyor; başlık kısaltılmaz |
| A1, A2, C1 | Durum çubuğu (9:41) çizilmez; yerine 44 birim üst boşluk verildi | Sistem çizer; golden'da `FakeViewPadding` ile taklit |
| A2 | Alt sayfa yaklaşık 40 birim daha uzun (üst kenar ~381, Figma ~423) | Bilgi satırı (Görev 5 `InfoRow`, 13/19) 350 birimde iki satıra kırılıyor; "Açıklama ekle" 48 birim dokunma yüksekliğinde |
| A2 | Önem seçenekleri 48 birim yüksek (Figma ~41) | AGENTS §8.1: her dokunulabilir öğe en az 48×48 |
| C1 | Figma metinleri kullanıldı (ARB değişti, aşağıda) | Global kısıt: Figma geçerli |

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
- Görev 6: ARB, C1'e göre değişti: `firstRunTitle` "İlk fikrini yaz", `firstRunBody` "Fikir önce havuza girer, 24 saat bekler, sonra araştırılır. Karar hep sende.", `firstRunAction` "Fikir yakala"; yeni anahtarlar `firstRunStepCapture` "Yakala", `firstRunStepResearch` "Araştır", `firstRunStepDecide` "Karar ver" (C1'deki üç adım kutusu).
- Görev 6: Başlık üst sınırı 120 domain'e taşındı (`ideaTitleMaxLength`, `domain/ideas/idea.dart`); depo ve yakalama sayfası aynı sabiti kullanır (sayfada `maxLength: ideaTitleMaxLength`). `Limits` gate sınırları içindir, başlık uzunluğu oraya konmadı.
- Görev 6: Görev 5'teki `ImportanceSelector` seçeneklerine önem noktaları eklendi (A2 ve A3'te seçeneklerde noktalar var); noktalar seçenek içinde ekran okuyucudan gizli.
- Görev 6: A2'de "Tek satır yeter…" metni yer tutucu değil, başlık alanının altında aynı kutuda yardım satırı (Figma'da yazılmış başlıkla birlikte görünüyor). "Vazgeç" Figma'daki gibi başlık satırının sağında. Doğrulama ya da beklenmeyen hata bu satırda ret renginde gösterilir.
- Görev 6 düzeltme: Alt sayfa perdesi `AppColors.scrim` = `metin/ana` %45 (`0x731E2340`); Figma'da değişken yok, A2 ve A4 PNG'lerinden örneklendi (sayfa `F3F5FC` → `9397A7`, beyaz → `9A9CA9`). Tema `bottomSheetTheme.modalBarrierColor` ve yakalama, kural ve gerekçe sayfaları bunu kullanır (golden A2 sayfa örneği RGB 147,150,167; Figma 147,151,167).
- Görev 6 düzeltme: A1'de sayaçlar → "Şu an araştırmada" ve odak kartı → "Havuz" arası `AppSpacing.section` (Figma 25 ve 26). Önem seçeneği etiketleri `AppTextStyles.label` (Figma). Fikir listesi yüklenemezse tek satırlık uyarının yanında "Yenile" (`ideaListsProvider` yeniden okunur); ayrıntı hata başına bir kez debug günlüğüne yazılır. Yakalama sayfası `_busy` bayrağını `finally` içinde bırakır.
- Görev 6: `AppSpacing`'e `tileGap` (10), `emptyIcon` (88), `emptyTop` (70), `emptyInset` (28) eklendi (A1 sayaçları, C1 düzeni).
- Görev 6: Golden testleri `debugDisableShadows = false` ve `EditableText.debugDeterministicCursor = true` ile çizilir (test ortamı gölgeleri keskin çizer); bayraklar test gövdesi içinde geri alınır. `AppHarness` (test/support) uygulamanın tamamını bellek içi veritabanıyla açar ve sonunda ağacı söküp veritabanını kapatır.
- Görev 6: `/fikir/:id` kabuğun dışında (A3'te alt gezinme yok); yakalama sayfası kök navigator'da açılır, alt gezinmenin de üstünü örter. Odak kartına dokunmak da detayı açar.
- Görev 7: ARB, Figma'ya göre değişti: `decisionOwnWords` "Kendi cümlenle yaz. Öneriden kopyalanmaz.", `decidedTitle` "Karara bağlanan". Yeni anahtarlar: `decisionVerdictLegend` "Karar" (A9 seçenek etiketi), `tagWithNote` "{tag} · {note}" (A10 etiketi: "Go · sırada", "Park · … yeniden bak"). `decisionTitle` ("Bu fikir yapılmalı mı?") Figma'da olmadığı için kullanılmadı; A9 başlığı `decide` ("Karar ver").
- Görev 7: A9/A10 üst satırı için `presentation/common/screen_header.dart` eklendi (brifte dosya adı yok; iki ekran aynı kalıbı kullanıyor).
- Görev 7: A10 kartında karar gerekçesi de gösterilir (`ideaDecisionProvider`, en çok iki satır); brifte yok, Figma'da var.
- Görev 7: `expectedStatus` = gönderim anında ekranda çizili durum (canlı `ideaProvider`); K3 sayfasından sonra yapılan ikinci çağrı da ilk dokunuştaki durumu gönderir. `InvalidTransitionError`, `StaleStateError` ve `NotFoundError` `StaleNotice` gösterir; "Yenile" `ideaProvider`'ı yeniden okur. Durum değişip Go geçersizleşirse Go seçimi düşer.
- Görev 7: Yeniden bakma tarihi: en erken yarın, en geç iki yıl sonrası (yerel gün); seçilen gün `DateTime.utc(y, m, d)`. "İki yıl" bir K kuralı olmadığından `Limits`'e değil `decision_screen.dart` içindeki `_revisitMaxYears` sabitine yazıldı.
- Görev 7 düzeltme: A9 ve A10 yükleme hatasını gizlemiyor. `ideaProvider` / `ideaListsProvider` hata verirse başlığın altında "Bir şey ters gitti (decision-load / decided-load)" ve "Yenile" (sağlayıcı yeniden okunur); ayrıntı hata başına bir kez debug günlüğüne yazılır. A9'da fikir artık yoksa (`null`) `StaleNotice` görünür. Ortak `presentation/common/load_failure.dart` (`LoadFailure`) eklendi; Fikirler ekranının `_Failure`'ı da bunu kullanır. Testler: `test/presentation/ideas/decision_load_error_test.dart` (3).
- Görev 7 düzeltme: İnceleme odak kartındaki "Karar ver" etiketinin normal ağırlıkta çizildiğini bildirdi. Ölçüldü: `SecondaryButton` metni `AppTextStyles.button` (SemiBold 600, 14), TASARIM "Gövde, düğme (SemiBold)" ile aynı; golden ile Figma A1 kırpıntıları yan yana aynı kalınlıkta (koyu piksel sayısı 1503 / 1576). Kod değişmedi; `ideas_screen_test` ağırlığı ve boyutu doğruluyor. Golden'lar değişmedi.
- Görev 7: `ToneTile` isteğe bağlı `onTap` aldı (Material + InkWell); `FocusCard` zorunlu `onDecide` aldı.
- Görev 8: ARB'ye yeni anahtarlar: `ideaDetailTitle` "Fikir" (A3 başlığı), `whenDate` "{date} {time}" (bugün/dün dışı zaman), `historyToday` "Bugün {time}", `historyYesterday` "Dün {time}" (Geçmiş zaman sütunu; Figma büyük harfle "Bugün 20:05").
- Görev 8: `idea_actions.dart` brifteki iki akışa ek olarak `setImportanceFlow` içerir (aynı hata eşlemesi). Akışlar `Future<void>` döndüğü için bayat durum ve beklenmeyen hata `ideaActionIssueProvider` (fikir başına, autoDispose `Notifier`) ile ekrana taşınır; ekran bunu eylem çubuğunda `StaleNotice` ya da `LoadFailure` (kod `start-research`, `reopen`, `importance`) olarak gösterir. "Yenile" fikir, geçmiş ve karar sağlayıcılarını yeniden okur. `NotFoundError` → `/fikirler`.
- Görev 8: Bir eylem sürerken detaydaki düğmeler pasif (çift dokunma ekranda da engellenir). `expectedStatus` = dokunuş anında çizili durum; kural sayfasından sonraki yeniden deneme de aynı durumu gönderir.
- Görev 8: K1 sayfasındaki araştırmadaki fikrin adı `repo.lists()` ile okunur; "Araştırmadakine git" `context.push('/fikir/<id>')`.
- Görev 8: Karara bağlanan fikirde önem seçici gösterilmez (salt okunur); Go kararında "Havuza geri al" yok (geçiş yok). Durum etiketi ve eylemler `AnimatedSwitcher`, bekleme kutusu / karar kartı `AnimatedSize` ile `AppMotion.of(context)` sürede geçer.
- Görev 8: `eventText` bozuk payload'da (bilinmeyen önem ya da karar değeri) tipin kendisini döndürür. Geçmiş eskiden yeniye (olay kimliği artan) listelenir.
- Görev 8 düzeltme: ARB `evCaptured` "Havuza girdi" → "Fikir yakalandı" (Figma A3). Detayda geçmiş ya da karar okunamazsa kart yerine "Bir şey ters gitti (idea-history / idea-decision)" ve "Yenile" görünür (önceden `.value` hatayı yutuyordu). `ImportanceSelector.onChanged` artık boş olabilir; detay bir eylem sürerken `null` verir (seçenekler pasif, ekran okuyucuda `enabled: false`). Golden'lar ve detay testleri örnek anı yerel duvar saatinden kurar (`DateTime(2026, 11, 24, 21, 5).toUtc()`, A10 için `DateTime(2026, 11, 19, 12).toUtc()`, detay testi yerel öğle); çizilen saat ve "bugün/dün" saat diliminden bağımsız. A3, A3-arastirmada, A3-karar, A4, C2-K1 golden'ları yenilendi; A1, A2, A9, A10, C1 değişmedi.
- Görev 8: `AppIconSize` (14, 18, 20) ve `AppDot.bullet` (5) sabitleri eklendi; yeni dosyalarda simge ve nokta boyutu sayı olarak yazılmadı.
- Görev 5: ARB `app_tr.arb` bir betikle üretildi (101 anahtar, her birine `@` açıklaması); `evImportance` ve `importanceSemantics` ICU `select` kullanır. `staleIdea` brif gereği web'deki "Sayfayı yenile" eki olmadan.

## Sorunlar
- Çözüldü: `audit.sh` ilk yazımda bulguyu yazdırıyor ama 0 ile çıkıyordu (boru hattı alt kabuğunda `found` kayboluyordu). `shopt -s lastpipe` ile düzeltildi; kırmızı/yeşil yeniden doğrulandı (geçici `lib/domain/_deneme.dart` ile 1, silince 0).
- Önlem: `mobile/.gitattributes` ile `*.sh` LF'e sabitlendi (Windows autocrlf `audit.sh`'yi bozmasın).
- Köke ait `.gitignore` `data/` kuralı `mobile/lib/data` ve `mobile/test/data` klasörlerini yok sayıyordu; `/data/` (yalnız kök) yapıldı.
- Görev 7: Widget testinde drift akışını (`watchHistory(...).first`) doğrudan beklemek test bölgesinde hiç bitmedi (sahte zaman); `tester.runAsync` ile okunuyor. Durdurulan test koşusu `flutter_tester` sürecini açık bıraktı ve sonraki koşu "Flutter failed to delete file at ...\build\native_assets\windows\sqlite3.dll" hatası verdi; süreç kapatılınca geçti.
- Görev 7: İlk tam `flutter test test/presentation` koşusunda `importance_dots_test.dart` "loading" aşamasında düştü (aynı koşuda yeni testler derlenemiyordu); tek başına ve sonraki tam koşuda geçti.
- Açık sorun yok.

## Ertelenen bulgular
- `flutter pub get` 3 paketin (`material_color_utilities`, `test_api`, `vector_math`) daha yeni sürümü olduğunu bildiriyor; SDK'ya sabitli geçişli bağımlılıklar, işlem gerekmiyor.

- Son inceleme düzeltmeleri (`fix(mobile): final review fixes for m1`): şema v1 anlık görüntüsü `mobile/drift_schemas/drift_schema_v1.json`; `NotReady.png` golden; fikir family sağlayıcıları `autoDispose`; `ideas_screen_test` saat diliminden bağımsız; `decide` içinde M2 işaret yorumu (bekleyen `research_brief` önerileri süresi dolar).
- Son incelemeden ertelenenler:
  - Bulunamadı eşlemesi tutarsız: detay `/fikirler`'e dönüyor, karar sayfası bayat uyarısı gösteriyor.
  - Eylem hatası gösterimi farklı: detayda "Yenile" var, karar ve yakalamada düz metin.
  - Akışlar yalnızca `Exception` yakalıyor (`Error` türleri geçiyor).
  - `nowProvider` uygulama ön plana dönünce yenilenmiyor (dakikalık tik beklenir).
  - Bekleme çipi testi periyodik tiki sınamıyor.
  - `audit.sh` grep'in 2 ile (hata) çıkmasını algılayamıyor.

## İlyas'tan beklenen
Kurulum yapıldı (24 Kasım). Güncelleme için: `adb install -r mobile/build/app/outputs/flutter-apk/app-release.apk` (APK yukarıda anlatıldığı gibi derlendi, commit edilmedi; `mobile/` içinde `flutter build apk --release` ile yeniden üretilir).

Uyarı: Uygulamayı kaldırmak verileri siler (yedek M4'te gelir). Güncellemeyi her zaman `install -r` ile yap; önce kaldırıp yeniden kurma.

Kabul listesi:
1. Uygulamayı aç, + ile bir fikir yaz ve havuza at; süre 10 saniyenin altında mı?
2. Fikri aç, "Araştırmaya al": 24 saat sayfası çıkmalı. Bir gerekçeyle aş; fikir araştırmaya geçmeli, Geçmiş'te istisna görünmeli.
3. İkinci bir fikir yaz ve araştırmaya almayı dene: K1 ve 24 saat aynı sayfada çıkmalı. "Bekle" de.
4. Araştırmadaki fikre Park ver (bir tarih seç), sonra Karara bağlananlar'dan aç ve gerekçeyle havuza geri al: bekleme 24 saatten yeniden başlamalı.
5. Bir fikri araştırmaya alıp Go ver: araştırma dosyası kuralı çıkmalı; gerekçeyle geçmeli.
6. Uygulamayı son uygulamalardan kapatıp yeniden aç: hepsi yerinde olmalı.
7. `docs/fikir-adaylari/2026-11-24-ilk-uc-fikir.json` içindeki üç fikri telefona elle yaz (KAPSAM §0, S3).

Kabulden sonra mimar raporu okur ve M2 planını yazar.

## Mimara sorular
- Kural sayfası metinleri Figma'dan farklı (A4, C2; tam metinler Görev 8 tasarım farkları tablosunda): Figma başlığı durumu söylüyor ("Bu fikir havuzda yeni", "Araştırmada zaten bir fikir var", "Kabul edilmiş araştırma dosyası yok", "Bir projede 8 gündür kanıt yok") ve gövdede kuralın gerekçesini tek paragraf yazıyor; kod Görev 5'ten gelen kural adı başlığını ("24 saat bekleme" …), web ile birebir engel metnini (`violationMessage`) ve ayrı neden cümlesini gösteriyor. A4'te K kod etiketi Figma'da yok, C2'de var. Figma metinlerine ve A4'te etiketsiz düzene geçilsin mi (engel metni web'den ayrışır, `web-farklari.md` gerekir)? Bileşen plan gereği değiştirilmedi.
- A10 Park etiketi brifteki biçimle ("Park · 12 Ocak 2027 tarihinde yeniden bak", `revisitOn(utcDate(revisitAt))`) 390 birim ekranda iki satıra kırılıyor; Figma kısa biçim kullanıyor ("Park · 12 Oca'da yeniden bak"). Kısa ay adı ve ekli biçim mi (TASARIM "Metin farkları" ek üretimini sakıncalı buluyor), yoksa tarih etiketin dışında ayrı satırda mı gösterilsin? Şimdilik brif uygulandı.
- **Şema v1 ve M2 (önemli).** Telefondaki gerçek veri v1 şemasında. Anlık görüntü `mobile/drift_schemas/drift_schema_v1.json` olarak commit edildi, `schemaVersion` değişmedi. M2, `suggestions` tablosunu eklemeden önce `onUpgrade` ve bu v1 anlık görüntüsünden bir geçiş testi ile başlamalı; aksi halde `adb install -r` sonrası veritabanı açılamaz, kaldırıp kurmak ise veriyi siler (yedek M4'te).
- **Denetim komutları KURALLAR ile `tool/audit.sh` arasında ayrışmış.** KURALLAR §3 ek kural 1 `grep -rn "DateTime.now()" lib/domain lib/data` diyor; `.` her karakterle eşleştiği için aynen çalıştırılınca yanlış bulgu veriyor (1 isabet: `clock.dart` içinde `DateTime now();`). `audit.sh` `grep -rnF "DateTime.now()"` kullanıyor. §9.2 "Denetim" renk komutu `\bColors\.` ile aynen çalıştırılınca 39 yanlış isabet veriyor (`AppColors.` kullanımları). Önerilen metinler:
  - §3.1: `grep -rnF "DateTime.now()" lib/domain lib/data` boş.
  - §9.2: `grep -rnE "Color\(0x|(^|[^A-Za-z_])Colors\.|CupertinoColors\.|Color\.fromARGB|Color\.fromRGBO" lib --include=*.dart | grep -v "presentation/theme/"` boş.
  - Not: `\bColors\.` `CupertinoColors.` ifadesini kaçırıyor (`\b` öncesi harf olmadığı için `Cupertino` içindeki `Colors` zaten eşleşmez); önerilen desen ikisini de yakalar. `audit.sh` aynı desene geçirilmeli.
