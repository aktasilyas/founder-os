# Founder OS mobil — ajan kuralları

Bu dosya proje açılınca `mobile/AGENTS.md` olur. `mobile/` altında çalışan her ajan bu kurallara uyar; kök `AGENTS.md` (çalışma protokolü) da geçerlidir. Kapsam: `docs/flutter/KAPSAM.md`.

Her kural diff'ten ya da bir komutla denetlenebilir. "Denetim" sütunundaki komutlar `mobile/` klasöründe, Git Bash'te çalışır; çıktı boşsa kurala uyulmuştur.

> Durum: yürürlükte (KAPSAM onaylandı, 24 Kasım). Açık maddelerin yanıtı `docs/flutter/KAPSAM.md` §0'dadır. M1'in ilk görevinde `mobile/AGENTS.md` olarak kopyalanır.

## 1. Komutlar

| Ne | Komut |
|---|---|
| Bağımlılık | `flutter pub get` |
| Kod üretimi (Drift) | `dart run build_runner build --delete-conflicting-outputs` |
| Biçim | `dart format --set-exit-if-changed lib test` |
| Analiz | `flutter analyze` (uyarı dahil sıfır bulgu) |
| Test | `flutter test` |
| Derleme | `flutter build apk --debug` |
| Telefona kur | `flutter install` (cihaz bağlıyken) |

Bir görev şu dördü yeşilken biter: biçim, analiz, test, derleme. Üretilen dosyalar (`*.g.dart`) commit edilir, böylece `build_runner` çalıştırmadan analiz geçer.

Flutter kanalı değiştirilmez (makinede 3.47.7 / Dart 3.13.5). `pubspec.yaml` içindeki `environment.sdk` ve `flutter` alt sınırları bu sürüme göre yazılır.

## 2. Klasör yapısı

```
mobile/
  AGENTS.md                ← bu dosya
  pubspec.yaml
  analysis_options.yaml
  l10n.yaml
  assets/
    fonts/                 ← Plus Jakarta Sans (OFL lisans dosyası dahil)
    templates/             ← web-saas.v1.json, mobile-app.v1.json
    agent/                 ← research_prompt_tr.txt
  lib/
    main.dart              ← yalnızca runApp ve ProviderScope
    app/                   ← bileşim kökü: router, provider bağlantıları, tema kurulumu
    domain/<alan>/         ← saf Dart: varlıklar, kurallar, depo arayüzleri, kullanım durumları
    data/<alan>/           ← Drift tabloları, depo gerçeklemeleri
    data/db/               ← AppDatabase, migration'lar, tetikleyiciler
    presentation/<alan>/   ← ekranlar, widget'lar, Riverpod notifier'ları
    presentation/common/   ← ortak widget'lar (düğme, etiket, kural sayfası, önem noktaları)
    presentation/theme/    ← ThemeExtension'lar, yazı stilleri, hareket süreleri
    l10n/                  ← app_tr.arb ve üretilen dosyalar
  test/                    ← lib/ ile aynı ağaç: test/domain, test/data, test/presentation
```

`<alan>`: `ideas`, `brief`, `plan`, `projects`, `decisions`, `backup`, `settings`. Yeni alan eklemek kapsamda tanımlı bir dilimin parçası olmalıdır.

## 3. Katman kuralları

| Katman | İçe aktarabilir | İçe aktaramaz | Denetim |
|---|---|---|---|
| `lib/domain/**` | `dart:core`, `dart:convert`, `dart:collection`, `package:meta`, `package:collection`, aynı katman | Flutter, Drift, Riverpod, go_router, `dart:io`, `dart:ui`, `data/`, `presentation/`, `app/` | `grep -rnE "package:(flutter\|drift\|riverpod\|flutter_riverpod\|go_router)\|dart:(io\|ui)\|/(data\|presentation\|app)/" lib/domain` |
| `lib/data/**` | `domain/`, Drift, `dart:io`, `path_provider` | `presentation/`, `app/`, `package:flutter/material.dart`, Riverpod | `grep -rnE "/(presentation\|app)/\|flutter/material\|riverpod" lib/data` |
| `lib/presentation/**` | `domain/`, Flutter, Riverpod, go_router, `l10n/` | `data/` | `grep -rn "/data/" lib/presentation` |
| `lib/app/**` | hepsi | — | Bileşim kökü: depo gerçeklemeleri yalnızca burada provider'a bağlanır |

Ek kurallar:

1. **Saat.** Domain `DateTime.now()` çağırmaz; zaman parametre olarak gelir. Kullanım durumları `Clock` arayüzünü (domain) alır; gerçeklemesi `app/`'tadır. Denetim: `grep -rnF "DateTime.now()" lib/domain lib/data` boş.
2. **Tek yazma yolu.** Veritabanına yalnızca `lib/data/**` yazar. Ekran ve notifier depo arayüzünü çağırır.
3. **Transaction.** Her durum değiştiren depo metodu tek `transaction` içinde hem durumu hem olayı yazar. Olay olmadan durum değişmez. Denetim: diff'teki her `update(`/`insert(` çağrısı aynı transaction'da bir `events` eklemesiyle eşleşir.
4. **Bayat durum.** Durum değiştiren yazma, okuduğu durumu transaction içinde yeniden denetler (`WHERE status = <beklenen>`); etkilenen satır 0 ise `StaleStateError` atılır ve arayüz "Bu fikir başka yerde değişti, yenile" gösterir. Async kod okuma ile yazma arasında başka bir dokunuşa izin verir; bu kural çift dokunmayı da kapsar.
5. **Olay kaydı.** `events` tablosunda UPDATE ve DELETE yoktur; tetikleyici bunu veritabanında da engeller. Denetim: `grep -rnE "update\(.*events\|delete\(.*events" lib` boş.
6. **Sahiplik.** Her depo `userId` alır; her sorgu `owner_id` ile filtreler. Yerel kullanıcı kimliği `local`.
7. **K7.** Ajandan gelen hiçbir veri durumu değiştirmez; yalnızca `suggestions` (ve M4'te `evidence`, `actor = agent`) tablosuna yazılır. Kabul, ret, karar, adım kapatma ve kural aşma yalnızca kullanıcı dokunuşundan gelir.
8. **Sınırlar.** 1 araştırma, 2 aktif proje, 24 saat, 7 gün yalnızca `lib/domain/ideas/limits.dart` içindeki `Limits` sabitinde yazılır. Denetim: diff'te bu dosya dışında `24`, `7` gibi kural sayısı yok.

## 4. Test kuralları

1. Domain fonksiyonları tablo güdümlü test edilir. Web'deki karşılığı olan her durum (`KAPSAM.md` §7) aynı Türkçe test adıyla taşınır; satır eksiltilmez.
2. Önce test: yeni davranışın testi yazılır, başarısız olduğu görülür, sonra kod yazılır.
3. Depo testleri bellek içi veritabanıyla çalışır (`NativeDatabase.memory()`), saat sabit bir `Clock` ile verilir.
4. Şema testleri her CHECK kısıtını, yabancı anahtarı ve `events` tetikleyicisini veritabanında dener.
5. Her kural sayfası (K1-K5) için bir widget testi: engel metni görünür, gerekçe boşken "Gerekçeyle aş" pasiftir.
6. Bir görev biçim, analiz, test ve derleme yeşilken commit ile biter. Kırmızı testle commit yok.
7. Test `skip` ile kapatılmaz. Kapatmak gerekiyorsa görev "takıldı" olur (§13).

## 5. Adlandırma

- Dosya `snake_case.dart`; sınıf `PascalCase`; fonksiyon, değişken `lowerCamelCase`; özel üye `_` ile başlar.
- Kod tanımlayıcıları İngilizcedir ve web'deki adın karşılığıdır (`canStartResearch`, `IdeaStatus.researching`). Yorumlar Türkçe olabilir.
- Veritabanı sütunları `snake_case`, Dart alanları `lowerCamelCase` (Drift varsayılanı).
- Ekran dosyası `<ad>_screen.dart`, alt sayfa `<ad>_sheet.dart`, notifier `<ad>_notifier.dart`, depo arayüzü `<ad>_repository.dart`, gerçekleme `drift_<ad>_repository.dart`.
- Olay tipleri web ile aynıdır (`idea.captured`, `research.started` …); yeni tip `KAPSAM.md` §4.1'e eklenmeden kullanılmaz.

## 6. Paketler

Yeni paket ekleme kuralı: paket adı, sürüm aralığı, neden gerektiği, yerleşik alternatifin neden yetmediği, lisansı ve ağ erişimi yapıp yapmadığı rapora yazılır; mimar onaylamadan `pubspec.yaml`'a girmez. Denetim: diff'te `pubspec.yaml` değiştiyse raporda onay satırı var.

Onaylanan ilk liste:

| Paket | Neden |
|---|---|
| `flutter_riverpod` | Durum yönetimi **[M]** |
| `drift`, `drift_flutter`, `drift_dev` (dev), `build_runner` (dev) | Veritabanı **[M]** |
| `go_router` | Yönlendirme **[M]** |
| `flutter_localizations` (SDK), `intl` | l10n |
| `path_provider` | Veritabanı ve yedek dosyası yolu |
| `share_plus` | "Ajana ver" ve yedek dışa aktarma için paylaşım sayfası |
| `file_picker` | "Dosya seç" ile içe aktarma |
| — (paket yok) | Paylaşım hedefi: `MainActivity` içinde yerel kod (M2 Görev 6). `receive_sharing_intent` denendi ve çıkarıldı: gelen dosyayı gönderenin verdiği adla önbelleğe yazıyordu (`../` ile veritabanının üzerine yazılabilir). Yerel kod içeriği 1 MB sınırıyla belleğe okur, dosya yazmaz |
| `uuid` | Kimlikler |
| `url_launcher` | Kaynak linkini dış tarayıcıda açmak; uygulama ağ isteği yapmaz |
| `meta`, `collection` | Domain'in izinli içe aktarmaları (§3) |
| `flutter_lucide` | Lucide simgeleri (Figma'daki simge seti; MIT, yalnızca Flutter'a bağımlı, yazı tipi olarak gömülü) |

Her paket yalnızca onu kullanan dilimde eklenir; kullanılmayan paket `pubspec.yaml`'a girmez.

Yasak paketler: Firebase ve Google Play Services istemcileri, analitik, hata raporlama, reklam, `google_fonts` (çalışma anında indirir), `http`/`dio` ve her türlü ağ istemcisi.

## 7. Metinler (l10n)

1. Bütün arayüz metinleri `lib/l10n/app_tr.arb` içindedir; ekranlar `AppLocalizations.of(context)` ile okur.
2. Widget'ta Türkçe metin sabiti yok. Denetim: `grep -rnP "Text\(\s*'|Text\(\s*\"" lib/presentation` ve `grep -rnP "[çğıöşüÇĞİÖŞÜ]" lib/presentation` boş (yorum satırları hariç).
3. Sayılı metinler ICU çoğul ve yer tutucuyla yazılır (`{hours} saat sonra`).
4. Tarih ve saat `intl`'in `DateFormat` ile `tr` yerel ayarında biçimlenir; elle birleştirilmiş tarih yok.
5. Ajan istem şablonu (`assets/agent/research_prompt_tr.txt`) arayüz metni değildir, ARB'de durmaz.
6. Metinlerde sıfır genişlikli birleştirmeyen karakter (U+200C) yok; bitişik harf sorunu yazı stiliyle çözülür (§9). Denetim: `grep -rnP "\x{200C}" lib assets` boş.

## 8. Erişilebilirlik

1. Her dokunulabilir öğe en az 48×48 dp. `IconButton` ve özel düğmeler `minimumSize: Size(48, 48)` ile.
2. Simgeli düğmede `tooltip` ya da `Semantics(label: …)`; yalnızca simge olan düğme etiketsiz kalmaz.
3. Önem noktaları gibi görsel göstergeler `Semantics` ile metne çevrilir ("Önem: yüksek").
4. Metin ölçeği 2.0'a kadar düzen bozulmaz; sabit yükseklikli metin kutusu yok.
5. Renk tek başına anlam taşımaz: durum etiketleri her zaman metinlidir.
6. Kontrast: metin/zemin çiftleri WCAG AA (normal metin 4.5:1). Figma'daki çiftler buna göre denetlenir; tutmayan çift rapora yazılır, kodda değiştirilmez.

## 9. Tema, renk ve yazı

1. Renkler Figma'daki `Renk` koleksiyonundan bir `ThemeExtension` sınıfına (`AppColors`) taşınır; alan adları değişken adlarının karşılığıdır (`metin/ana` → `textPrimary`, `durum/arastirma-zemin` → `statusResearchBg` …). Eşleme tablosu `presentation/theme/app_colors.dart` başında yorum olarak durur.
2. Kodda elle renk yok. Denetim: `grep -rnE "Color\(0x\|(^\|[^A-Za-z_])Colors\.\|CupertinoColors\.\|Color\.fromARGB\|Color\.fromRGBO" lib --include=*.dart | grep -v "presentation/theme/"` boş. `audit.sh` aynı deseni kullanır.
3. Plus Jakarta Sans `assets/fonts/` altına gömülür ve `pubspec.yaml`'da tanımlanır; çalışma anında indirme yok.
4. Bitişik harfler kapalı: tema yazı stilleri `fontFeatures: [FontFeature.disable('liga')]` taşır (Türkçede "fi" i'nin noktasını yutuyor). Denetim: `presentation/theme/` içindeki her `TextStyle` bu özelliği taşır.
5. Aralıklar, köşe yarıçapları ve gölgeler `presentation/theme/` içindeki sabitlerden gelir; ekranlarda sayı olarak yazılmaz. Değerler `docs/flutter/TASARIM.md` içindedir.

## 10. Hareket

1. Hareket yalnızca bir durum değişikliğini gösterirken kullanılır (sayfa açılışı, kart durumunun değişmesi, hata kutusunun belirmesi). Süsleme animasyonu yok.
2. Süre ve eğri tek yerde: `AppMotion.standard = 200 ms`, `Curves.easeOut`. Denetim: `grep -rn "Duration(milliseconds" lib | grep -v presentation/theme` boş.
3. `MediaQuery.disableAnimationsOf(context)` doğruysa süre sıfırdır; her geçiş bu kontrolden geçer.

## 11. Hata gösterimi

1. Kural engeli (K1-K5) çıkmaz sokak değildir: kural sayfası nedeni, durumu ve çıkış yolunu ("Bekle" / "Gerekçeyle aş") aynı yerde gösterir. Kural engeli `SnackBar` ile gösterilmez.
2. Doğrulama hatası alanın yanında görünür; araştırma dosyası hataları alan yoluyla listelenir (`KAPSAM.md` §5.3).
3. Bayat durum (`StaleStateError`) tek satırlık uyarı ve yenileme eylemiyle gösterilir.
4. Beklenmeyen hata kullanıcıya teknik iz göstermez; "Bir şey ters gitti" metni ve hata kodu gösterilir, ayrıntı `debugPrint` ile yalnızca debug derlemesinde yazılır.
5. `print(` yok. Denetim: `grep -rn "print(" lib | grep -v debugPrint` boş.
6. Hata yutulmaz: boş `catch {}` yok. Denetim: `grep -rnP "catch\s*\([^)]*\)\s*\{\s*\}" lib` boş.

## 12. Commit

- Biçim: `tür(kapsam): özet`, özet İngilizce ve küçük harfle başlar (repo geçmişiyle aynı). Tür: `feat`, `fix`, `test`, `refactor`, `docs`, `chore`. Kapsam: `mobile-domain`, `mobile-data`, `mobile-ui`, `mobile`.
- Bir commit bir görevdir; üretilen dosyalar kaynak değişikliğiyle aynı commit'tedir.
- `mobile/build/`, `.dart_tool/`, yerel veritabanı ve yedek dosyaları commit edilmez (`.gitignore`).

## 13. Çalışma protokolü

Kök `AGENTS.md` içindeki protokol geçerlidir:

1. Her plan için `docs/superpowers/reports/<plan-dosya-adı>-rapor.md` tutulur: Durum, Plandan sapmalar, Sorunlar, Ertelenen bulgular, İlyas'tan beklenen, Mimara sorular.
2. Her görevin sonunda rapor güncellenir, commit atılır, push edilir.
3. Takılınca dur: aynı hatada iki deneme, plan ile kodun çelişmesi, Figma'da olmayan bir ekran, eksik izin ya da onaysız paket. Raporu "takıldı" yap, push et, tahminle ilerleme.
4. `docs/superpowers/ACIK-KONULAR.md` değiştirilmez; yeni bulgu rapora yazılır.

## 14. Yapılmayacaklar

1. Ağ: `INTERNET` izni yalnızca debug manifestinde (Flutter'ın sıcak yeniden yükleme için eklediği); `android/app/src/main/AndroidManifest.xml` içinde yok. Denetim: `grep -n "android.permission.INTERNET" android/app/src/main/AndroidManifest.xml` boş.
2. Uygulama içinden LLM ya da ücretli API çağrısı yok.
3. Hesap, giriş, senkron, bulut yedeği yok.
4. Ajan için köprü yok: yerel sunucu, soket, ADB, ortak klasör izleme, MCP.
5. Kural aşmayı, kararı ya da adım kapatmayı otomatik yapan kod yok; bunlar yalnızca kullanıcı dokunuşuyla tetiklenir.
6. Figma'da çizilmemiş ekrana kod yazılmaz (§13.3). `docs/flutter/TASARIM.md` içindeki "kalıptan türetilir" listesi çizilmiş sayılır.
7. iOS, tablet düzeni ve koyu tema için kod yazılmaz.
8. Web uygulamasının (`src/`) koduna dokunulmaz; yalnızca okunur.
9. `ACIK-KONULAR.md` ve mimarın plan dosyaları değiştirilmez.

## 15. Köprü dönemi (K3, 25 Kasım 2026): yukarıdaki kuralların değişen yerleri

Yön değişikliğiyle uygulama İlyas'ın bilgisayarındaki köprüye bağlanır. Bu bölüm çelişen eski maddelerin yerini alır; diğer her şey geçerlidir.

1. **Ağ (§14.1, §14.4 yerine).** Ana manifestte `INTERNET` izni ve `android:usesCleartextTraffic="true"` vardır: köprü Tailscale ağı içinde düz HTTP ile dinler, trafiği Tailscale şifreler. Uygulama yalnız kullanıcının Ayarlar'da girdiği köprü adresine istek atar; başka hiçbir alan adına, analitik ya da hata raporlama servisine bağlanmaz. Denetim: `grep -rnE "https?://" lib --include=*.dart | grep -v "^lib/l10n/"` boş (adres koda yazılmaz).
2. **Paketler (§6'ya ek).** Onaylı: `http` (köprü istekleri ve SSE), `flutter_secure_storage` (köprü belirteci), bir Markdown gösterici (`flutter_markdown_plus`; pub.dev'de bakımı sürmüyorsa güncel resmî ardılı, seçim rapora yazılır). `http` yasak listesinden çıkar; `dio`, Firebase, analitik, reklam yasağı sürer.
3. **Katman (§3'e ek).** Yeni alan `team`. `lib/domain/team/**` saf Dart'tır (§3 domain satırı aynen). `lib/data/team/**` ek olarak `package:http` ve `flutter_secure_storage` içe aktarabilir. Köprü belirteci yalnız güvenli depoda durur; günlüğe, hata metnine ve Drift veritabanına yazılmaz.
4. **Karar (§14.5 aynen, köprü için de).** Onay, ret, yeniden deneme, iptal ve sınır aşma isteği yalnız kullanıcı dokunuşundan çıkar; uygulama hiçbirini kendiliğinden göndermez.
5. **Tasarım (K4, 25 Kasım).** Köprü dönemi ekranlarının kaynağı Figma'daki `D · Köprü ve ofis` bölümüdür; ölçü, metin ve türetme kuralları `docs/flutter/D-EKRANLAR.md`, görüntüler `docs/flutter/ekranlar/d/`. `K3-EKRANLAR.md` yalnız orada anılan davranışlar için geçerlidir. Yalnız mevcut tema değerleri ve `presentation/common/` bileşenleri kullanılır; yeni renk ve yazı stili eklenmez.
6. **Eski akış.** Fikirler sekmesi (M1, M2) bu planda değişmez. "Ajana ver" ve içe aktarma akışının kaldırılması ayrı bir planın işidir.
7. **Ofis sahnesi (§10.1'e istisna).** Yalnız Bugün ekranındaki ofis sahnesinde, çalışan karakter için döngülü hafif hareket (2 dp, 1200 ms) kullanılabilir; `MediaQuery.disableAnimationsOf` doğruysa durur. Süre `AppMotion` içinde tanımlanır. Başka hiçbir yerde döngülü hareket yoktur.
8. **Ham köprü metni.** Köprünün olay metni ekranda doğrudan gösterilmez; `domain/team/activity_text.dart` çevirir. Domain Türkçe cümle kurmaz, cümle l10n'da üretilir.
