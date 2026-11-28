# SPRINT-1 / S2 raporu: not sayfası, D17 harcama, D3 kusurları

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s2-not-sayfasi-harcama.md` · Issue #37 · Dal `is/37-s2-not-sayfasi-harcama` · Taban `449b9b2`

## Durum

Bitti — İlyas'ın kabulünü bekliyor (telefonda S5).

## Kaldığı yer

- Son biten görev: Düzeltme turu R1 (mimarın issue #37 yorumu 7235855544).
- Sıradaki görev: yok; mimarın R1 kabulü ve S5 kabul koşusu.
- Yarım kalan iş: yok.

## Görevler

| Görev | Durum | Commit | Denetim |
|---|---|---|---|
| 1. Not sayfası (D14–D15) | bitti | `53d847b` | biçim, analiz temiz; `note_sheet_test.dart` 9/9; tam koşu tabanda 1041/1041 |
| 2. Eylemler ve hata eşlemesi | bitti | `787366c` | biçim, analiz temiz; `flutter test` 1060/1060 |
| 3. Kapılarda "Düzelt" | bitti | `33dbe7b` | biçim, analiz temiz; `flutter test` 1070/1070 |
| 4. D13 "Düzeltme iste" ve "İstek ekle" | bitti | `def38bf` | biçim, analiz temiz; `flutter test` 1080/1080 |
| 5. D17 harcama | bitti | `4d0ffbb` | biçim, analiz temiz; `flutter test` 1107/1107 |
| 6. D3 kusurları (A38) | bitti (madde 1 nedeni ertelendi) | `f9aa6d3` | biçim, analiz temiz; `flutter test` 1115/1115 |
| 7. Teslim | bitti | (bu commit) | `origin/main` birleştirildi (`f7c3db8`); biçim, analiz temiz; `flutter test` 1115/1115; `flutter build apk --debug` başarılı |

### Görev 1

- Yeni `lib/presentation/team/widgets/note_sheet.dart`: `showNoteSheet(...)` ve `NoteSheet`. Parametreler: başlık, açıklama, alan etiketi, ipucu satırı (isteğe bağlı rol avatarı + metin), düğme metni, `onSubmit` (`Future<String?>`; dönen metin hata, `null` başarı). Başarıda `true` ile kapanır, vazgeçilirse `false`.
- Not alanı en az 4, en çok 8 satır; `maxLength: 500` (fazlası yazılamaz), sağ altta `"<n>/500"` (`noteCounter`, yeni ARB anahtarı). Gönderilen not kırpılır.
- Düğme kırpılmış not boşken ve istek sürerken kapalı; çift dokunuş tek `onSubmit`. Hata metni düğmenin üstünde (`statusNoGoFg`, `liveRegion`), not korunur, yeniden gönderim yalnız dokunuşla.
- Düzen: başlık, açıklama, alan ve ipucu kayan bölümde; hata ve düğme altta sabit, sayfa `viewInsets` kadar yukarıda (klavyenin üstünde).
- Testler: boş/boşluk notta kapalı; sayaç; 500 sınırı; en az 4 satır; çift dokunuş; hata; başarı ve vazgeç; metin ölçeği 2.0 + 320 dp; klavye açıkken düğme görünür ve 48 dp.

### Görev 2

- `ProjectDetailNotifier`: `revise(note)` (kapıdaki işe, `gateJob`; kapı yoksa istek gitmez) ve `addRequest(text, {refSeq, overrideReason})`. `DetailAction`'a `revise` ve `request` eklendi.
- **Tek gönderim:** `_run` başarıda `busyAction`'ı hemen boşaltmıyor; yeniden okuma (`reload()`, uçuştaki okuma varsa onun ardından gelen son okuma) bitince boşaltıyor. `dropFeature` dahil bütün eylemler için geçerli. Hata ve "gönderilmedi" yollarında eskisi gibi hemen boşalır.
- **`201` sonrası çözümleme hatası:** `TeamGateway.addRequest` dönüş türü `Future<TeamFeature?>` oldu. Gerekçe: köprü `201` verdiyse istek kaydedilmiştir; gövde çözülemezse hata atmak ekranı "yeniden dene"ye iter ve ikinci istek doğurur. Null "kabul edildi, madde bilinmiyor" demektir; liste yeniden okumayla gelir. Bugün dönen maddeyi kullanan çağıran yok.
- **Hata eşlemesi (`_failure`):** `400`/`403`/`404`/`409` gövdesinde `error` metni ya da `rule` yoksa `Unexpected('<kod>')` (ekranda "Bir şey ters gitti (<kod>)."); `rule` taşıyan gövde `Rejected` kalır. `403` de aynı kurala alındı (eskiden JSON olan ama `error`'suz 403 çıplak "403" metniyle `Rejected` oluyordu). Akıştaki `404` için ayrı `_streamGone`: bildirimci akışın bittiğini `Rejected` ile tanıdığından orada `Rejected` korunur.
- **Sözleşmesi değişen mevcut testler (silinmedi, güncellendi):**
  - `http_team_gateway_test.dart` "gövdesi JSON olmayan 409 yine Rejected" → "… Unexpected("409") (S2)".
  - `http_team_gateway_test.dart` "addRequest: seq ya da başlık yoksa biçim hatası" → "addRequest: 201 ve çözülemeyen gövde başarıdır (null)" (üç bozuk gövdeyle).
  - `http_team_gateway_test.dart` "addRequest: POST gövdesi ve 201 madde": dönüş null olabildiği için `f!`.
  - `project_detail_notifier_test.dart` "approve: çift çağrıda tek istek…": `busyAction`'ın boşalması yeniden okumadan sonra denetleniyor.
  - `test/support/fake_team.dart`: `getGate` (okumayı bekletmek için) ve `addRequestUndecodable` eklendi; `addRequest` türü güncellendi.
- Yeni testler: `revise` doğru işe ve notla, kapı yokken gitmez, `409` metni döner; `addRequest` üç biçim; başarıdan sonra okuma bitmeden ikinci eylem (`addRequest`, `dropFeature`) `ActionIgnored`; `dropFeature` meşguliyeti; `201` + bozuk gövde başarı ve tek istek; `409 activeProjects` kural ve adlarla; geçitte `error`'suz `400/404/409` `Unexpected`, `rule`'lu gövde `Rejected`.

### Görev 3

- Eylem çubuğu (`project_detail_screen.dart`) planın tablosuna göre: kapsam "Düzelt" / "Onayla" + "Reddet ve durdur"; plan "Düzelt" / "Onayla" + "Projeyi durdur"; maddeli birleştirme (kapıdaki işin `featureSeq`'i dolu) "Düzelt" / "Birleştir" + "Projeyi durdur"; maddesiz (K4) birleştirme eski "Reddet" / "Birleştir" çubuğu, metin düğmesi yok. Metin düğmesi `statusNoGoFg`, 13/18 SemiBold, 48 dp dokunma alanı; bugünkü ret akışını (gerekçe sayfası, `reject`) açar.
- "Düzelt" not sayfasını (Görev 1) açar; başlık, açıklama, ipucu ve avatar kapıya göre (şef / mimar / geliştirici), düğme "Düzeltmeye gönder". Gönderim `ProjectDetailNotifier.revise`; hata metni (`409 "Bu kapıda düzeltme istenemez."` dahil) sayfada kalır.
- Akış: köprünün `kullanici` ajanlı `"Düzeltme istendi: <not>"` satırı yeni `ActivityKind.userRevised` ile "Düzeltme istedin · <notun ilk satırı>" (not yoksa "Düzeltme istedin") olur. D10'da son işi `revised` olan aşamanın etiketi karar verilmiş sayılır (`go` tonu; eskiden "sürüyor" tonuyla görünüyordu).
- D11 ve D16 kart çizimlerine dokunulmadı.
- Golden: `D4.png` ve `D4-ozetsiz.png` yeniden üretildi (çubuk "Düzelt" / "Onayla" + "Reddet ve durdur"); yeni `D14.png` (plan kapısı üstünde açık "Planı düzelt" sayfası, D14 görüntüsündeki örnek notla). `D5.png` K4 (maddesiz) birleştirme kapısıdır, değişmedi. Bugün ayrı bir plan kapısı golden'ı yok; yeni golden açılmadı, D14 bunu kapsıyor. `D1*.png` değişmedi.
- Sözleşmesi değişen mevcut testler: `project_detail_screen_test.dart` kapsam ve plan kapısındaki "Reddet" testleri metin düğmesine ("Reddet ve durdur", "Projeyi durdur") taşındı; plan kapısında sayfa başlığı da "Projeyi durdur" olduğu için sayfanın açıldığı gövde metniyle denetleniyor. `activity_text_test.dart` "'Düzeltme istendi' henüz tanınmaz (S2): ham" → "… userRevised (S2)"; kullanıcıdan gelmeyen satır için ham kalma testi eklendi. `activity_l10n_test.dart` tablosuna iki `userRevised` satırı.
- Yeni testler: dört kapı satırı; "Düzelt" → sayfa → `revise` doğru işe ve notla, başarıda kapı kartı ve çubuk kalkar; kapsam ve birleştirme başlık/ipucu; `409` metni sayfada, not korunur; akış metni; 320 dp + metin ölçeği 2.0.

### Görev 4

- `roadmap_screen.dart`: birleşmiş satırda "Düzeltme iste" (`accent`, 48 dp) → D15 not sayfası (başlık, açıklama `"“<ad>” birleşti…"`, "Ne düzeltilsin?", "Koşan iş bitince sıra buna gelir", "Düzeltme işi ekle"; `refSeq` = satırın sırası). Altta sabit birincil "İstek ekle" → not sayfası, `refSeq`'siz, "İsteği ekle".
- İkisi de yalnız `canRequest`: `roadmap` var, proje `stopped` değil, arşivli değil. Birleşmiş projede görünür.
- `409 activeProjects`: kural sayfası (K2, köprünün metni ve aktif proje adları) açılır; gerekçe verilirse aynı istek `overrideReason` ile bir kez gider; vazgeçilirse ikinci istek yok, not sayfası sınır metniyle açık kalır.
- Hata metinleri (`Rejected`) sayfada aynen; başarıda liste yeniden okunur, yeni madde etiketiyle görünür. Eylem sürerken ve yeniden okuma bitene dek düğmeler kapalı (Görev 2).
- "İstek ekle" sayfasının açıklama, alan etiketi ve ipucu metni D-EKRANLAR'da yazılı değildi; yeni metinler: "Notun yol haritasına yeni iş olarak girer; sırası gelince mimar görev tanımını yazar.", "Ne eklensin?", "Sıradaki işler bitince sıra buna gelir" (ARB'de "yeni metin" notuyla).
- Golden: `D13.png` yeniden üretildi ("Düzeltme iste" satırı ve alttaki "İstek ekle"); yeni `D15.png`. D13 kurulumu D15 ile ortak `faturaRoadmap` işlevine alındı. `D1*.png` değişmedi.
- Yeni testler (`roadmap_screen_test.dart`): "Düzeltme iste" yalnız birleşmiş satırda ve 48 dp; `refSeq` doğru; "İstek ekle" `refSeq`'siz ve başarıda yeni satır; birleşmiş projede görünür; plan onaysız ve durdurulmuş projede yok; köprünün üç hata metni aynen; sınır aşımı gerekçe sorar, bir kez yeniden gönderir; vazgeçince ikinci istek yok; metin ölçeği 2.0.

### Görev 5

- Yeni saf `lib/domain/team/usage_summary.dart`: `compactTokens` (sayı ve birim; metni l10n kurar: "980 bin", "1,8 Mn"; binler tam sayıya yuvarlanır, bine yuvarlanınca 1.000 olacak sayı milyon yazılır, `,0` yazılmaz), `modelFamily` ("claude-sonnet-5-5" → "Sonnet"; tanınmayan olduğu gibi), `usageSummary(project)` (koşu = `usage` taşıyan iş; toplam token girdi + çıktı + önbellek okuma + yazma; süre ve tutar `usage.total`'dan; iş `roadmap.merged/total`, yol haritası yoksa yok; ajanlar tokene göre büyükten küçüğe, oran en büyüğe göre, model o ajanın `usage` taşıyan son işinden; işe göre `featureSeq` grupları yol haritası sırasıyla, düzeltme turu `verifyFix`/`reviewFix`/`userFix` nedenli koşmuş iş sayısı, süren madde `active`; `featureSeq`'siz işler "Kuruluş" satırı ve geçen aşamalar).
- Yeni `lib/presentation/team/usage_screen.dart` (`/proje/:id/harcama`, `router.dart`): proje ekranının durumunu (`projectDetailProvider`) okur, ayrıca istek atmaz. `usage` null ya da koşu yoksa tek cümle. Tutar 0 ise ikinci cümle yazılmaz; tutar `NumberFormat('#,##0.00', 'tr')`.
- Proje menüsünde "Harcama" yalnız `usage` varken; iş koşarken de ("İşi iptal et" ile birlikte) görünür.
- Rolün çubuğu ekran okuyucudan gizli (ad ve token satırda okunuyor); `LinearProgressIndicator`'a sayı olmayan anlam değeri verilemiyor.
- Sapma: "Kuruluş" alt yazısındaki aşama adları mevcut `stageName` metninden küçük harfle türetildi (yeni ARB anahtarı açılmadı). Golden örneğinde yol haritası `1/5` (görüntüde `2/5`; örnekte yalnız 1. madde birleşmiş olduğu için sayıyı tutarlı tuttum) ve koşu sayısı `10` (görüntüde 14).
- Yeni testler: sayı biçimi tablosu (0, 999, 1.000, 80.400, 980.000, 999.499, 999.500, 1.049.999, 1.050.000, 1.800.000, 12.345.678); `modelFamily`; toplamlar; yol haritasız; ajan sırası, oran, model; işe göre gruplama, düzeltme turu, sürüyor, Kuruluş (`usage_summary_test.dart`). Ekran: menüde satır (koşarken de) ve gezinme; `usage` null iken menüde yok ve yol doğrudan açılınca boş durum; koşusuz boş durum; özet; tutar 0; role göre sıra, model, çubuk oranı; işe göre alt yazılar; metin ölçeği 2.0 + 320 dp; `tokenText`, `costText` (`usage_screen_test.dart`). Ortak örnek veri `test/support/team_usage.dart`.
- Golden: yeni `D17.png`. Başka golden değişmedi.

### Görev 6

- **Madde 2 (kapandı):** "Şu an" kartında süre ayrı metin (`now-card-duration`); etkinlik iki satırda kesilse de süre görünür. `NowCard` artık `Clock` alır ve ekranda dururken dakikada bir (`nowCardTick`) yeniden çizilir; kart kalkınca zamanlayıcı iptal edilir. Saat `clockProvider`'dan.
- **İstemci bağlanma durumu:** `ProjectDetailState.feedReady` akış bağlanınca (`onConnected`), ilk olay gelince ya da akış hata bildirince `true` olur. İlk okuma bitmiş, koşan iş var ve akış henüz hazır değilse akış kartı "Henüz olay yok" yerine "Akışa bağlanılıyor…" (yeni ARB metni) gösterir.
- **Madde 1 (nedeni bulunamadı, dur kuralı):** Ertelenen bulgulara bakın; tahminle düzeltme yazılmadı.
- Sözleşmesi değişen mevcut testler: `project_detail_screen_test.dart` "'Şu an' kartı rol, şimdiki etkinlik ve süre" etkinlik ve süreyi ayrı metin olarak, kartın içinde arıyor; "bağlantı koparsa şerit…" testinde etkinlik metni artık iki yerde (kart ve akış) bulunuyor (`findsNWidgets(2)`; eskiden kartta süreyle birleşik tek metindi).
- Yeni testler: uzun etkinlikte süre görünür; saat ilerleyince olay gelmeden süre değişir; ekrandan çıkınca bekleyen zamanlayıcı kalmaz; bağlanma metni bağlantıdan önce görünür, sonra "Henüz olay yok"; koşan iş yokken bağlanma metni yok; bildirimcide `feedReady` üç yol.
- Golden: `D3*.png` ve `D12.png` yeniden üretilmedi; tam koşuda değişmeden geçtiler (kısa etkinlikte süre aynı yere çiziliyor).

### Görev 7

- `git fetch origin`; `origin/main`'de yalnız belge değişiklikleri vardı (PR #39, #42; S4 henüz birleşmemiş). Merge commit ile alındı (`f7c3db8`), çakışma yok; `--force` ve `rebase` yok.
- Üç denetim yeşil: `dart format --set-exit-if-changed lib test` temiz, `flutter analyze` sıfır bulgu, `flutter test` **1115 geçti / 1115** (taban 1041).
- `flutter build apk --debug` başarılı (`buildpp\outputslutter-apkpp-debug.apk`; telefona kurulmadı, kurulum S5'te).
- Kapsam: fark yalnız izinli dosyalarda; `presentation/today/**`, `team_providers.dart`, `D1*.png`, `goldens/failures/**`, `pubspec.*`, `lib/data/db/**`, `sse_parser.dart` değişmedi.

`git diff --stat origin/main...HEAD`:

```
 ...-11-28-sprint-1-s2-not-sayfasi-harcama-rapor.md | 107 +++++
 mobile/lib/app/router.dart                         |   7 +
 mobile/lib/data/team/http_team_gateway.dart        |  30 +-
 mobile/lib/domain/team/activity_text.dart          |  13 +
 mobile/lib/domain/team/team_gateway.dart           |   6 +-
 mobile/lib/domain/team/usage_summary.dart          | 210 ++++++++++
 mobile/lib/l10n/app_localizations.dart             | 300 ++++++++++++++
 mobile/lib/l10n/app_localizations_tr.dart          | 176 +++++++++
 mobile/lib/l10n/app_tr.arb                         | 261 +++++++++++++
 mobile/lib/presentation/team/activity_l10n.dart    |   2 +
 mobile/lib/presentation/team/all_steps_screen.dart |   3 +-
 .../presentation/team/project_detail_notifier.dart |  83 +++-
 .../presentation/team/project_detail_screen.dart   | 142 ++++++-
 mobile/lib/presentation/team/roadmap_screen.dart   | 135 ++++++-
 mobile/lib/presentation/team/usage_screen.dart     | 431 +++++++++++++++++++++
 .../presentation/team/widgets/highlight_feed.dart  |   7 +-
 .../lib/presentation/team/widgets/note_sheet.dart  | 265 +++++++++++++
 mobile/lib/presentation/team/widgets/now_card.dart |  93 +++--
 mobile/test/data/team/http_team_gateway_test.dart  |  43 +-
 mobile/test/domain/team/activity_text_test.dart    |  26 +-
 mobile/test/domain/team/usage_summary_test.dart    | 219 +++++++++++
 mobile/test/goldens/D13.png                        | Bin 101153 -> 111004 bytes
 mobile/test/goldens/D14.png                        | Bin 0 -> 88074 bytes
 mobile/test/goldens/D15.png                        | Bin 0 -> 107936 bytes
 mobile/test/goldens/D17.png                        | Bin 0 -> 121928 bytes
 mobile/test/goldens/D4-ozetsiz.png                 | Bin 90558 -> 92424 bytes
 mobile/test/goldens/D4.png                         | Bin 112354 -> 114557 bytes
 mobile/test/goldens/screens_golden_test.dart       |  81 +++-
 .../test/presentation/team/activity_l10n_test.dart |   7 +
 .../team/project_detail_notifier_test.dart         | 122 ++++++
 .../team/project_detail_screen_test.dart           | 272 ++++++++++++-
 .../presentation/team/roadmap_screen_test.dart     | 213 ++++++++++
 .../test/presentation/team/usage_screen_test.dart  | 174 +++++++++
 .../presentation/team/widgets/note_sheet_test.dart | 205 ++++++++++
 mobile/test/support/fake_team.dart                 |  10 +-
 mobile/test/support/team_usage.dart                | 110 ++++++
 36 files changed, 3657 insertions(+), 96 deletions(-)
```

## Düzeltme turu R1

Mimarın incelemesi (PR #40, uç `3e4825c`; issue #37 yorumu 7235855544). Her madde önce kırmızı testle (sekiz yeni test ilk koşuda düştü), sonra kod. Commit'ler madde kümesine göre ayrı.

| Madde | Commit | Ne yapıldı | Test |
|---|---|---|---|
| 1. Gönderilmeyen istek başarı sayılıyordu | `d1b56b1` | `ActionIgnored` artık not sayfasına "Gönderilemedi. Ekran güncellendi, yeniden dene." döner (yeni `actionNotSent`); sayfa açık, not korunur. Kapı ekranı ve yol haritası | kapı sayfa açıkken kapandı → `reviseCalls` boş, sayfa açık, ileti; yol haritasında başka eylem sürerken istek → `addRequestCalls` boş, sayfa açık, ileti |
| 2. `201` + geçersiz UTF-8 hata sayılıyordu | `63838d7` | Geçit `2xx` gövdesini bayt olarak alır (`_callBytes`/`_sendBytes`); `addRequest` çözümü (UTF-8 dahil) kendi `try` bloğunda, hata `null` (başarı). Öteki uçlarda geçersiz UTF-8 `Unexpected('format')` (eskiden ham `FormatException` sızardı) | geçersiz baytlı `201` → `null`, tek istek |
| 3. Not sayfası istek sürerken kapatılabiliyordu | `8165cda` | `PopScope(canPop: !_busy)` (geri tuşu ve dışarı dokunma) ve istek sürerken dikey sürüklemeyi yutan boş tanıyıcı | istek sürerken dışarı dokunma, aşağı sürükleme ve geri → sayfa açık; bitince kapanır; istek yokken sürükleyince kapanır |
| 4. "0,00 $" yazılabiliyordu | `f3f73fb` | Yuvarlanmış tutar `0,00` ise ikinci cümle yok | 0,004 → yok; 0,005 → "0,01 $" |
| 5. Sıfır süre "1 dk" görünüyordu | `f3f73fb` | Özet kutusunda "0 dk"; "İşe göre"de sıfır sürede süre yazılmaz. `durationText`'e dokunulmadı | süresi 0 olan iş: "0 dk", "5 bin token", "1 dk" yok |
| 6. `await` sonrası `context` | `d1b56b1` | `roadmap_screen._send` `l`'yi `await`'ten önce alır, `_failureText` `l`'yi parametre alır | (davranış değişmedi; 1. maddenin testleri kapsar) |

İsteğe bağlı üçü de bu turda yapıldı:
- Boş ya da yalnız boşluk `error` metni olan `400/404/409` → `Unexpected` (`63838d7`; test: üç kod).
- `revise` için "yeniden okuma bitene dek ikinci eylem `ActionIgnored`" bildirimci testi (`f48f701`).
- `_lowerStage` kopyası kalktı: `activity_l10n.dart`'ta tek `lowerFirstTr`; `activitySentence` ve D17 onu kullanır (`f3f73fb`).

Denetimler: `dart format --set-exit-if-changed lib test` temiz, `flutter analyze` sıfır bulgu, `flutter test` **1124 / 1124**. Golden değişmedi. `origin/main` turdan beri ilerlemedi (`8e62249`), birleştirme gerekmedi. Mimarın Soru 1 yanıtı not edildi: ayrı "Düzeltmeye gönderdin" metni gerekmiyor.

## Plandan sapmalar

- Görev 1: bileşen testten önce yazıldı; testler ilk koşuda yeşil geçti, "kırmızı" adımı ayrıca görülmedi. Testler bileşenin davranışını tek tek denetliyor; sonraki görevlerde sıra plana uygun tutulacak.

## Sorunlar

- Çözülen (Görev 2–4 push'u): dal `git checkout -b … origin/main` ile açıldığı için `origin/main`'i izliyordu; Görev 2–4'teki çıplak `git push` reddedildi, komutta `-q` ve çıktı süzgeci olduğundan ret görünmedi ve issue'ya "push edildi" diye yazıldı. Mimar issue'da bildirdi (yorum 7230439857). `git push -u origin is/37-s2-not-sayfasi-harcama` ile düzeltildi (`53d847b..def38bf`, force yok); `main`'e bir şey gitmedi. O günden beri push açık hedefle yapılıyor ve uzak uç `git ls-remote` ile denetleniyor.

- Çözülen: ilk `flutter test` denemesi arka planda süren taban koşusu `build/native_assets/windows/sqlite3.dll` dosyasını tuttuğu için başlayamadı ("Flutter failed to delete file"). Taban koşusu bitince yeniden koşuldu, geçti.

## Ertelenen bulgular

- **A38 madde 1 (D3 ilk açılışta ~20 sn "Henüz olay yok"):** neden kodla ve testle kanıtlanamadı; plandaki dur kuralı gereği düzeltme yazılmadı. İncelenenler: köprü `GET /api/projects/{id}/events` başlığı hemen boşaltıyor ve her olaydan sonra `FlushAsync` yapıyor (`bridge/src/FounderOs.Bridge/Api/ServerSentEvents.cs`); `EventHub.SubscribeProjectAsync` önce canlı kanala kaydolup sonra depodaki geçmişi veriyor (`bridge/src/FounderOs.Bridge/Application/EventHub.cs:53-92`); istemci ayrıştırıcısı (`sse_parser.dart`) parçaları satır sonunda hemen veriyor; bildirimci ilk okumayı ve aboneliği aynı mikro görevde başlatıyor. Bunların hiçbiri 20 sn'lik bekleme üretmiyor. Olası açıklama (kanıtsız): ilk akış isteğinin başlıkları 15 sn içinde gelmeyince `timeout` → `Unreachable` → 2 sn bekleme → ikinci bağlantıda geçmiş gelir (≈17–20 sn); bu durumda ekranda "Bağlantı koptu, yeniden deneniyor…" şeridi de görünmüş olmalıydı. S5 telefon koşusunda ilk açılışta şeridin görünüp görünmediği ve köprü günlüğündeki akış isteği zamanları bakılırsa neden ayrışır. İstemci artık bu arada "Akışa bağlanılıyor…" gösteriyor.

## İlyas'tan beklenen

Telefonda kabul S5'te.

## Mimara sorular

1. Görev 3: "`revised` iş karar olarak 'Düzeltmeye gönderdin' görünür" cümlesinin yerini koddan çıkaramadım. Uygulamada işin kararı ayrı bir metinle gösterilmiyor; kararlar yalnız akıştaki `kullanici` satırlarıyla görünür ve köprü düzeltmede tek satır yazar (`"Düzeltme istendi: <not>"`, `bridge/src/FounderOs.Bridge/Api/JobEndpoints.cs:90`). Bu satırı "Düzeltme istedin · <not>" yaptım, `revised` işi D10'da karar verilmiş saydım; "Düzeltmeye gönderdin" metni eklenmedi. Başka bir yer kastedildiyse düzeltme turunda yazarsınız.
