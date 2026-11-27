# SPRINT-1 / S2 raporu: not sayfası, D17 harcama, D3 kusurları

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s2-not-sayfasi-harcama.md` · Issue #37 · Dal `is/37-s2-not-sayfasi-harcama` · Taban `449b9b2`

## Durum

Sürüyor.

## Kaldığı yer

- Son biten görev: Görev 3 (kapılarda "Düzelt").
- Sıradaki görev: Görev 4 (D13'te "Düzeltme iste" ve "İstek ekle").
- Yarım kalan iş: yok.

## Görevler

| Görev | Durum | Commit | Denetim |
|---|---|---|---|
| 1. Not sayfası (D14–D15) | bitti | `53d847b` | biçim, analiz temiz; `note_sheet_test.dart` 9/9; tam koşu tabanda 1041/1041 |
| 2. Eylemler ve hata eşlemesi | bitti | `787366c` | biçim, analiz temiz; `flutter test` 1060/1060 |
| 3. Kapılarda "Düzelt" | bitti | (bu commit) | biçim, analiz temiz; `flutter test` 1070/1070 |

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

## Plandan sapmalar

- Görev 1: bileşen testten önce yazıldı; testler ilk koşuda yeşil geçti, "kırmızı" adımı ayrıca görülmedi. Testler bileşenin davranışını tek tek denetliyor; sonraki görevlerde sıra plana uygun tutulacak.

## Sorunlar

- Çözülen: ilk `flutter test` denemesi arka planda süren taban koşusu `build/native_assets/windows/sqlite3.dll` dosyasını tuttuğu için başlayamadı ("Flutter failed to delete file"). Taban koşusu bitince yeniden koşuldu, geçti.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Telefonda kabul S5'te.

## Mimara sorular

1. Görev 3: "`revised` iş karar olarak 'Düzeltmeye gönderdin' görünür" cümlesinin yerini koddan çıkaramadım. Uygulamada işin kararı ayrı bir metinle gösterilmiyor; kararlar yalnız akıştaki `kullanici` satırlarıyla görünür ve köprü düzeltmede tek satır yazar (`"Düzeltme istendi: <not>"`, `bridge/src/FounderOs.Bridge/Api/JobEndpoints.cs:90`). Bu satırı "Düzeltme istedin · <not>" yaptım, `revised` işi D10'da karar verilmiş saydım; "Düzeltmeye gönderdin" metni eklenmedi. Başka bir yer kastedildiyse düzeltme turunda yazarsınız.
