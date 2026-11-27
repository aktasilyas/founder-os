# M2 mobil araştırma dosyası — rapor

## Durum
sürüyor — İlyas'ın telefon kabulünü bekliyor

## Kaldığı yer
Görev 1-8 bitti (son kod commit'i 83ace53). Görev 9: yedek alındı, release APK 25 Kasım 09:52'de `adb install -r` ile kuruldu, uygulama açıldı ve M1 verisi yerinde (ana ekranda 2 karar; yedekte 2 fikir, 2 karar, 9 olay). Sıradaki: İlyas'ın kabul listesi, sonra dalın son incelemesi.

Görev 9 (kısmi; telefon yok):
- Adım 1 doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` **315 test geçti**; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- `flutter build apk --release` başarılı: `mobile/build/app/outputs/flutter-apk/app-release.apk` 62 227 815 bayt (59,3 MB); repoya girmez. Release birleşik manifestte `INTERNET` yok (yalnız `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`); ana `AndroidManifest.xml`'de de yok.
- `adb devices` boş: telefon bağlı değil. Yedek ve kurulum yapılmadı, `adb` ile hiçbir şey çalıştırılmadı.

Görev 8 çıktıları:
- `presentation/brief/brief_summary_card.dart` (A7): `BriefSummaryCard(BriefRecord record)`; etiket "Ajan önerisi" (ışıltılı) / "Kabul edildi"; Özet; "Rakipler" sayaçlı, ilk üç rakip (ad, "Fiyat: …" yoksa "Boşluk: …", `SourceChip`); "Şikâyetler · n" ve "Arama kaydı · n" satırları (48 birim, chevron) ve kartın kendisi A8'i açar (`briefRoute` → `/fikir/<BriefRecord.ideaId>/dosya`); en sonda nötr kutu "Ajanın önerisi: Go" + "{n} rakip · {m} şikâyet · {k} kaynak" (k = farklı `sourceUrl`, `briefSourceCount`).
- `presentation/brief/brief_screen.dart` (A8): `BriefScreen(ideaId)`; üst satır etiket + "Panodan/Dosyadan/Paylaşımla · <historyTime>"; bölümler TASARIM sırasıyla ayrı kartlarda; boş bölüm "Kayıt yok."; düzenleme altında hukuki not; her trendde "zayıf sinyal"; her kaynaklı kayıtta alan adı çipi ve "erişim YYYY-AA-GG" (KAPSAM A8, web ile aynı); trendde "Yön: …"; öneri nötr kutuda gerekçe ve "Güven: …". Alt çubuk A7 ile aynı (yalnız araştırmadaki fikrin bekleyen/kabul edilmiş dosyasında); ret sonrası detaya döner.
- `presentation/brief/widgets/source_chip.dart`: `SourceChip(url)`; yalnız `isFullHttpUrl` ise bağlantı (dokun → `openExternal`, açılamazsa "Bağlantı açılamadı."; uzun bas → panoya, "Adres kopyalandı"); dokunma alanı 48 birim; ekran okuyucu etiketi tam adres. Diğer değerler dokunulamayan düz metin. `widgets/brief_section.dart`: bölüm kartı, sayaç rozeti, kayıt, madde listesi, `RecommendationBox`, `briefVerdictLabel`, `briefSourceCount`.
- `presentation/brief/brief_actions.dart`: `acceptBriefFlow` (onaysız, "Dosya kabul edildi"), `rejectBriefFlow` (`showReasonSheet`: "Dosyayı reddet" / "Ret gerekçesi bir sonraki isteme eklenir." / "Neden reddediyorsun?" / "Reddet"), `BriefActions` (bekleyen: Reddet + Kabul et; kabul edilmiş: birincil "Karar ver"). Hatalar `ideaActionIssueProvider(record.ideaId)`'ye; `mapActionError` artık `BriefStateError` → `StaleIssue`.
- `presentation/brief/share_listener.dart`: `ShareListener(router:, child:)`, `FounderOsApp`'in `MaterialApp.router(builder:)` içinde bir kez. `initState`'te önce `initialShare` sıraya girer, sonra `incomingShares()`'a tek abonelik; paylaşımlar sırayla işlenir: metin/dosya → `importBrief(via: share)`; `SharedTooLarge` → `ExtractionProblem(TooLarge())` ("Dosya çok büyük (en fazla 1 MB)."), `SharedUnreadable` → `ShareUnreadable`; her paylaşımdan sonra `resetShare`; başarıda `openImportedIdea` + "Dosya içe aktarıldı", hatada `showImportSheet(initial:)`; beklenmeyen depo hatası "Paylaşılan dosya içe alınamadı (share-import)." bildirimi.
- A9: bu turda kabul edilmiş dosya varsa fikir kartında go tonunda "Araştırma dosyası kabul edildi"; karar alanları boş başlar. K3 sayfası (`showRuleSheet(onBackToBrief:)`): araştırmadaki fikirde K3 kartında birincil "Araştırma dosyasına dön" (sayfayı ve A9'u kapatır, detaya gider; detay altta değilse açar), altında Bekle / Gerekçeyle aş.
- Ortak: `common/action_bar.dart` `IssueActionBar` (detaydaki `_ActionBar` taşındı); `StatusTag(icon:)`; `AppIconSize.tag`, `AppBrief` (rozet 24, madde 7, çip en fazla 160).
- Görev 7 artıkları: (a) odak kartı dosya akışı değer vermeden "Araştırma dosyası bekleniyor" ve "Ajana ver" göstermez (birincil "İncele"); akış hatası kartta `LoadFailure('brief-load')` + "Yenile". (b) A5 adım daireleri 2-3 nötr (`bgField` / `textSecondary`), "Ajana ver" ve not simgesi `LucideIcons.sparkle`; A6 hata yolu, mesajı ve ipucu 12 birim (yol 500). (c) A6'da dosya seçiminden vazgeçmek "Yeniden dene" hedefini ve vurguyu eski yönteme geri koyar. (d) "Hataları kopyala" hatası `debugPrint('copy-issues: …')`.
- Testler: `brief_summary_card_test.dart` (4), `brief_screen_test.dart` (3), `share_listener_test.dart` (4), `focus_card_brief_test.dart` (2), `decision_screen_test.dart` +1 (K3 dön), `import_sheet_test.dart` +1 (vazgeçme), `action_error_test.dart` +1; `brief_card_test.dart` A7 kartına göre güncellendi; `ideas_error_test.dart` köprüyü override eder. `FakeAgentBridge.incomingCalls`; `richBriefJson` (Figma A8 örnek verisi).
- Golden'lar: `A7.png`, `A8.png` (390 × 3102, içerik boyu) yeni; `A3-arastirmada.png` (kabul edilmiş dosyayla, artık A5'ten farklı), `A9.png` (kabul satırıyla), `C2-K3.png` ("Araştırma dosyasına dön"), `A1.png`, `A5.png`, `A5-reddedildi.png`, `A6.png` yenilendi.
- RED: yeni test dosyaları derlenemedi (`Error when reading 'lib/presentation/brief/brief_screen.dart'`, `Undefined name 'BriefSummaryCard'`); derlenen testlerde 8 davranış kırmızısı (ör. soğuk paylaşımda `Found 0 widgets with type "IdeaDetailScreen"`, odak kartında yüklenirken "Araştırma dosyası bekleniyor" bulundu, K3'te `PrimaryButton` "Araştırma dosyasına dön" yok, vazgeçmeden sonra seçim `false`). GREEN: `flutter test test/presentation` 94 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 315 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- Yeni paket yok.

Görev 8 tasarım farkları (golden ↔ `docs/flutter/ekranlar/`, 1× ölçü):

| Ekran | Fark | Neden |
|---|---|---|
| A7 | Üç rakip gösteriliyor (Figma üç rakipten ikisini çiziyor); alt satır "Fiyat: …" / "Boşluk: …" önekli (Figma "Fiyat yalnızca teklifle" ve öneksiz ikinci satır) | Brif "ilk üç rakip"; önek fiyat ile boşluğu ayırır |
| A7 | Rakip satırı ve kaynak çipi 48 birim yüksek (Figma ~40); kartın altı (öneri kutusu) 844 ekranda çubuğun altında kalıyor | AGENTS §8.1 dokunma alanı |
| A7 | Sayılar örnek veriden: "Şikâyetler · 2", "Arama kaydı · 4", "3 rakip · 2 şikâyet · 8 kaynak" (Figma 5 / 9 / 14) | Figma A7 sayıları A8'in kendi verisiyle tutarsız; golden A8 verisini kullanır |
| A5, A7, A8 | Sağ üstte "⋯" menüsü yok | Menünün içeriği KAPSAM/TASARIM'da tanımlı değil; çizilmemiş ekran yazılmaz (§14.6). Mimara soru |
| A7 | Başlık iki satır, açıklama yok | Örnek veri M1 golden'larıyla ortak |
| A8 | Üst satır "Panodan · Bugün 21:05" (Figma "agent:claude · bugün 21:40"); "Örnek veri" çipi yok | Kaynak geliş yoludur (ajan adı bilinmez, web-farklari); `historyTime` mevcut metni büyük harfle başlar; örnek veri çipi çizilmez (global kural) |
| A8 | Her kaynak çipinin yanında "erişim 2026-11-24"; trendde "Yön: yatay" satırı | KAPSAM A8 "her kaynaklı satırda alan adı ve erişim tarihi"; web `brief-view.tsx` yönü gösterir |
| A8 | Boy 3102 (Figma 2811) | 48 birim çip satırları, erişim tarihi ve yön satırı |
| A8 | Öneri başlığı 18/24 kalın (`titleM`), bölüm başlıkları 13/19 soluk | Tema stilleri; Figma ölçüsü ~17-18 ve ~12-13 |
| A3 araştırmada | Kabul edilmiş dosyayla A7 kartı "Kabul edildi" etiketli, alt çubukta birincil "Karar ver" | Figma'da çizilmedi; brif (A7 kabul hâli) |
| A9 | Fikir kartında go tonunda "Araştırma dosyası kabul edildi" (Figma ile aynı); başlık iki satır; "Aktif proje 0/2" bilgi kutusu yok | Örnek veri; proje sayacı M3 |
| C2 K3 | K3 kartında birincil "Araştırma dosyasına dön" (Figma "Araştırmaya dön" metni ve yeri farklı), altında Bekle / Gerekçeyle aş | Brif metni ve sırası |
| A5 | Adım daireleri 2-3 artık nötr, "Ajana ver" simgesi tek dört köşeli ışıltı (`sparkle`) | Görev 7 farkı kapatıldı |
| A6 | Yol ve mesaj 12 birim, satır aralığı 16 (Figma: glif yüksekliği 12, satırdan satıra 18); ipucu 12 birim, tek satır (Figma ile aynı); yol ağırlığı 500 | Ölçüm: Figma A6 hata kutusu satır bantları 625-636 / 643-654 (12 px, aralık 18), ipucu 350 birime tek satır sığıyor; 12/18 tema stili yok, `label` 12/16 kullanıldı; yol Figma'da da orta kalınlık |
| A1 | Odak kartında "Ajana ver" simgesi `sparkle` | Görev 7 farkı kapatıldı |

Görev 7 bitti (feat(mobile-ui): hand to agent, import sheet and brief steps card).

Görev 7 çıktıları:
- `presentation/brief/brief_providers.dart`: `briefRepositoryProvider`, `currentBriefProvider` (`StreamProvider.autoDispose.family<BriefRecord?, String>`, `watchCurrent`), `researchPromptTemplateProvider` (`rootBundle.loadString(..., cache: false)`; önbelleği provider tutar).
- `presentation/brief/import_flow.dart`: `ImportOutcome` (`ImportDone(ideaId)`, `ImportFailed(problem)`), `ImportProblem` (`ClipboardEmpty`, `FileUnreadable`, `ShareUnreadable`, `ExtractionProblem(Extraction e)`, `SchemaProblem(issues)`), `importBrief(ref, raw:, via:)`, `importFromSource(ref, via)` (pano/dosya; vazgeçme `null`; `PickedFileTooLarge` → `ExtractionProblem(TooLarge())`, `PickedFileUnreadable` → `FileUnreadable`), `importProblemLine`, `issuesForAgent` (KAPSAM §5.3; kök hatada yalnız mesaj), `handToAgent` (istem; bu turda reddedilmiş dosya varsa gerekçesi; önce `copyText`, "Kopyalandı", sonra `shareText`), `openImportedIdea`, `showNotice`.
- `presentation/brief/import_sheet.dart` (A6): `showImportSheet(context, {initial})`, iki seçenek (son yöntem vurgulu), ret tonunda hata kutusu (yol + mesaj), ipucu, "Hataları kopyala" / "Yeniden dene" (son yöntemi yineler; paylaşım sonucunda yok), diğer hatalar tek satır; depo hatası `LoadFailure` (`brief-import`).
- `presentation/brief/brief_card.dart`: `ResearchBriefSection` (A5 detayı), `BriefStepsCard` (Bekleniyor / Reddedildi, ret gerekçesi satırı kartın üstünde, adım 1 metni "Ret gerekçesi isteme eklenir."), `BriefStatusCard` (bekleyen/kabul edilmiş: geçici başlık + etiket, A7 Görev 8'de).
- `presentation/brief/brief_status_text.dart`: `BriefPhase` (süresi dolmuş = dosya yok), `briefStatusLine`.
- `ideas/widgets/focus_card.dart`: dosya durumu satırı; solda "Ajana ver" (birincil; bekleyen/kabul edilmişte "İncele" → detay), sağda "Karar ver" (ikincil). `idea_detail_screen.dart`: araştırmada dosya bölümü, alt çubukta ikincil "Karar ver". `app/bootstrap.dart`: `DriftBriefRepository` bağlandı. `theme/app_metrics.dart`: `AppStep` (numara 28, adım düğmesi en az 160).
- Test desteği: `AppHarness` artık `briefs` (`DriftBriefRepository`) ve `bridge` (`FakeAgentBridge`) taşır; `test/support/brief_fixture.dart` (`briefJson`, `briefJsonWithTwoIssues`, `agentReply`).
- Testler: `test/presentation/brief/brief_card_test.dart` (4), `import_sheet_test.dart` (9), `ideas_screen_test.dart`'a odak kartı dört durum + Ajana ver + İncele; `idea_detail_screen_test.dart`'ta araştırmadaki "Karar ver" artık ikincil.
- Golden'lar: `A1.png`, `A2.png` (A1 arkada), `A3-arastirmada.png` (artık A5 içeriği; Görev 8 kabul edilmiş dosyayla yeniler) yenilendi; `A5.png`, `A5-reddedildi.png`, `A6.png` yeni.
- Gelen paylaşım (`ShareListener`, `incomingShares`, `resetShare`) Görev 8'de; bu görev bağlamadı.
- RED: `flutter test test/presentation/brief test/presentation/ideas/ideas_screen_test.dart` derlenemedi (`Error when reading 'lib/presentation/brief/brief_card.dart'`, `The getter 'briefCardTitle' isn't defined`). GREEN: `flutter test test/presentation` 77 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 297 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- Yeni paket yok.

Görev 7 tasarım farkları (golden ↔ `docs/flutter/ekranlar/`, 1× ölçü):

| Ekran | Fark | Neden |
|---|---|---|
| A1 | Başlık örnek veride "(ücretli paket)" ekiyle iki satır; selamda ad ve avatar yok (M1 ile aynı) | Örnek veri M1 golden'larıyla ortak |
| A5 | Kartın altında M1'in önem kartı ve geçmişi duruyor (Figma A5'te yok); başlık iki satır | M1 davranışı (önem seçimi, geçmiş) korundu; Figma çerçevesinde bu öğeler çizilmemiş |
| A5 reddedildi | Figma'da çizilmedi: aynı kart, etiket "Reddedildi" (ret tonu), kartın üstünde ret tonlu bilgi satırı "Önceki dosya reddedildi: …", adım 1 metni "Ret gerekçesi isteme eklenir." | Brif; bilgi satırı kalıbı |
| A6 | Hata yolları 13 pt yarı kalın; arkadaki A5 başlığı iki satır olduğundan kart sayfanın altında daha yukarıda | Örnek veri |
| A6 tek satırlık hata | Figma'da çizilmedi: seçeneklerin altında ret renginde tek satır, düğme yok (seçeneğe yeniden dokunmak yeniden dener) | KAPSAM §5.3 "tek satırlık hata" |

Görev 6 bitti (fix(mobile): accept only foreign content uris in share target).

Görev 6 inceleme düzeltmesi 2:
- `MainActivity.isForeignContentUri`: `EXTRA_STREAM` yalnız şeması `content` olan ve yetkisi (`<kullanıcı>@` öneki atılmış, küçük harf) bu paket adına eşit olmayan, `<paket>.` ile başlamayan adresse açılır. `file://`, `android.resource://` ve uygulamanın kendi sağlayıcıları (`….flutter.share_provider`, `….androidx-startup`) akış açılmadan `unreadable` olur. Neden: `openInputStream` bunları uygulamanın kendi kimliğiyle açar; gönderen özel dosyaları (veritabanı dahil) paylaşım diye okutabilirdi. Dart eşlemesi değişmedi (`unreadable` → `SharedUnreadable`, mevcut testlerde); `shareFromMessage` belgesine not eklendi.
- Dart dinlemeden gelen sıcak paylaşım kuyruğu en fazla 3 (`MAX_QUEUED_SHARES`); fazlasında en eski düşer.
- Yerel kod için birim test altyapısı yok; RED/GREEN yok, davranış Görev 9'da cihazda (kendi `file://` ve `content://<paket>.flutter.share_provider/…` paylaşımı → okunamaz).
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 280 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` ve `--release` başarılı; release birleşik manifestte `INTERNET`/`STORAGE`/`MEDIA` yok.

Görev 6 inceleme düzeltmesi 1 commit: fix(mobile): native in-memory share target, size caps and safe external links.

Görev 6 inceleme düzeltmesi 1:
- **Kritik (veri kaybı):** `receive_sharing_intent` 1.9.0 `FileDirectory.getDataColumn` her `content://` `EXTRA_STREAM`'i Dart çalışmadan `File(cacheDir, <gönderenin _display_name'i>)` yoluna temizlemeden kopyalıyordu; `../app_flutter/founder_os.sqlite` adı veren bir gönderen veritabanının üzerine yazabilirdi. Paket çıkarıldı; paylaşım hedefi `MainActivity.kt` içinde yerel kod: `SEND` + `text/plain`/`application/json` için `EXTRA_TEXT` (CharSequence da) ya da `contentResolver.openInputStream(EXTRA_STREAM)` arka plan iş parçacığında en fazla `MAX_SHARE_BYTES + 1` bayt belleğe okunur (`MAX_SHARE_BYTES` = 1 MB + 3 bayt BOM payı = Dart `maxImportReadBytes`); aşılırsa `tooLarge`, fazlası tamponlanmaz. Hiçbir dosya yazılmaz; görünen ad yalnız etiket (`/` sonrası). Kanallar: `founder_os/share` (`getInitialShare`, `reset`; okuma sürerken gelen `getInitialShare` sonucu bekletilir) ve `founder_os/share/events` (Dart dinlemeden gelen sıcak paylaşım kuyrukta bekler).
- Yeniden teslim: `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` taşıyan niyet ve `savedInstanceState != null` iken gelen niyet yok sayılır; okunan `SEND` niyeti `setIntent(Intent(ACTION_MAIN))` ile değiştirilir.
- Bozuk paylaşım (ne `EXTRA_TEXT` ne `EXTRA_STREAM`, başka MIME, bozuk ek, okuma hatası) `unreadable` → `SharedUnreadable`; Dart eşlemesi `shareFromMessage` beklenmeyen her biçimde `SharedUnreadable` verir, hata atmaz.
- Yeni türler: `SharedTooLarge` (`IncomingShare`) ve `PickedFileTooLarge` (istisna). Dosya seçici önce `PlatformFile.lengthSync()` ile boyutu denetler, sonra `readCapped` akışı en fazla `maxImportReadBytes` okur; aşılırsa `PickedFileTooLarge`.
- `openExternal` yalnız `isFullHttpUrl` geçen adresi açar (`isSafeExternalLink`); `javascript:`, `intent:`, `file:`, `content:`, `https://ornek` hiç denenmeden `false`. `FakeAgentBridge` aynı kuralı uygular.
- `compileSdk` yeniden `flutter.compileSdkVersion` (37 yalnız eklenti içindi; ilk sürümdeki sapma ve mimara soru kapandı).
- Paketler: `share_plus` 13.3.1, `file_picker` 13.4.1, `url_launcher` 6.3.3 (değişmedi); `receive_sharing_intent` yok.
- Birleşik manifest (`flutter build apk --release` sonrası): `INTERNET`, `STORAGE`, `MEDIA` yok; yalnız önceden de var olan `…DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (androidx.core). Debug: yalnız Flutter'ın debug `INTERNET`'i.
- Testler: `test/app/platform_agent_bridge_test.dart` yeniden yazıldı (`shareFromMessage` metin/dosya/UTF-8/tooLarge/9 bozuk biçim/varsayılan ad, `readCapped` sınır içi/aşım ve akışın bırakılması/bilinen boyut, `maxImportReadBytes`, sahte kanal ile soğuk başlangıç + reset ve kanal hatasında null, `openExternal` altı güvensiz link, `isSafeExternalLink`); sözleşme testine `openExternal` reddi, `PickedFileTooLarge` ve `SharedTooLarge`. Yerel kod cihazda Görev 9'da.
- RED: `flutter test test/app test/presentation/brief` derlenemedi (`Method not found: 'shareFromMessage'`, `receive_sharing_intent` çözülemedi). GREEN: aynı komut 24 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 280 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` ve `--release` başarılı.

Görev 6 ilk commit: feat(mobile): agent bridge for share, clipboard, file picker and share target.

Görev 6 çıktıları:
- `presentation/brief/agent_bridge.dart`: `sealed IncomingShare` (`SharedText(text)`, `SharedFile(name, text)`, `SharedUnreadable()`), `PickedFile(name, text)`, `PickedFileUnreadable` (istisna), `abstract interface class AgentBridge` (`shareText`, `copyText`, `readClipboardText`, `pickJsonFile`, `initialShare`, `incomingShares`, `resetShare`, `openExternal`), `agentBridgeProvider` (override edilmezse `UnimplementedError`).
- `app/platform_agent_bridge.dart`: `PlatformAgentBridge` — `SharePlus.instance.share(ShareParams(text: …))`, Flutter `Clipboard`, `FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json', 'txt'])` + `readAsBytes` ve katı UTF-8 çözme, `ReceiveSharingIntent` (`getInitialMedia`/`getMediaStream`/`reset`), `launchUrl(..., mode: LaunchMode.externalApplication)` (`PlatformException` → `false`). `shareFromMedia` eklentinin listesini çevirir: ilk öğe; `text` türünde var olan mutlak yol dosya, değilse metin; `file` türünde `application/json` ya da `text/*` (MIME yoksa `.json`/`.txt`) UTF-8 okunur; resim/video/url, başka MIME, okunamayan ya da UTF-8 olmayan dosya `SharedUnreadable`.
- `app/bootstrap.dart`: `agentBridgeProvider.overrideWithValue(PlatformAgentBridge())`.
- `test/support/fake_agent_bridge.dart`: `FakeAgentBridge` (çağrıları kaydeder; `clipboard`, `picked`, `pickUnreadable`, `initial`, `emitShare`, `openResult` testten verilir).
- Manifest: `MainActivity` `launchMode="singleTask"`; `SEND` + `DEFAULT` için `text/plain` ve `application/json` intent filtreleri; `<queries>` içinde `VIEW` + `https` (izin değil).
- `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md` §6: `receive_sharing_intent` seçildi.
- Paketler (çözülen sürümler): `share_plus` 13.3.1 (`share_plus_platform_interface` 7.2.0, `cross_file` 0.3.5+5), `file_picker` 13.4.1 (`android_file_picker` 2.2.1, `file_picker_platform_interface` 4.3.0), `receive_sharing_intent` 1.9.0, `url_launcher` 6.3.3 (`url_launcher_android` 6.3.35). Lisanslar: share_plus, url_launcher BSD-3; file_picker MIT; receive_sharing_intent Apache-2.0. Hiçbiri ağ isteği yapmaz.
- Birleşik manifestte paketlerin ekledikleri: `share_plus` → `ShareFileProvider` (exported=false) ve `SharePlusPendingIntent` alıcısı; `file_picker` (`android_file_picker`) → `<queries>` `GET_CONTENT`/`OPEN_DOCUMENT`/`OPEN_DOCUMENT_TREE`/`CREATE_DOCUMENT`; `url_launcher` → `WebViewActivity` (exported=false); `receive_sharing_intent` → hiçbir şey. **Yeni izin yok.** Debug birleşik manifest: `INTERNET` yalnız Flutter'ın debug manifestinden; release birleşik manifest (`flutter build apk --release` sonrası): `INTERNET`, `STORAGE`, `MEDIA` yok. İki manifestte de görülen `…DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (signature düzeyi, androidx.core) paketlerden önceki release manifestinde de vardı.
- Testler: `test/presentation/brief/agent_bridge_contract_test.dart` (6 test: pano, başlangıç paylaşımı bir kez/`resetShare` sonrası null, kayıt, dosya seçme/okunamaz/vazgeçme, akış, provider hatası); `test/app/platform_agent_bridge_test.dart` (9 test: `shareFromMedia` eşlemesi geçici dosyalarla, UTF-8 çözme, `ReceiveSharingIntent.setMockValues` ile soğuk başlangıç + reset). Gerçek paylaşım sayfası, seçici ve tarayıcı Görev 9'da cihazda.
- RED: `flutter test test/presentation/brief/agent_bridge_contract_test.dart` derlenemedi (`agent_bridge.dart`, `fake_agent_bridge.dart` yok; ör. `Error: Undefined name 'agentBridgeProvider'`). GREEN: aynı dosya 6 test geçti. Platform testi gerçeklemeden sonra yazıldı; ilk çalıştırmada BOM beklentisi (dart:convert BOM'u atıyor) ve Windows'ta `/` ile başlamayan mutlak yol yüzünden düştü; kod `File.isAbsolute`'a geçti, beklenti düzeltildi.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 271 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.

Görev 5 bitti (feat(mobile): research prompt asset; idea-research skill without fos), sıradaki Görev 6.

Görev 4 inceleme düzeltmesi 1:
- **Kural: saklanmış dosyalar gevşek okunur; saklanmış veri asla yeniden doğrulanmaz.** `parseBrief` + `validateBrief` yalnız içe almada (`submit`) çalışır. Yeni `domain/brief/brief_decoding.dart` `decodeStoredBrief(Object?)` hiçbir girdide hata atmaz: eksik/yanlış türde metin → `''` (`pricing` → null), liste değilse boş liste, listedeki yanlış türde öğe atlanır, bilinmeyen enum → en temkinli değer (`Strength.weak`, `TrendDirection.unknown`, `BriefVerdict.park`, `Confidence.low`). Bozuk JSON metni boş nesne sayılır. `DriftBriefRepository._toRecord` bunu kullanır; önceki sürümde güncel kuralların reddettiği saklı dosya (K3'ü karşılayan kabul edilmiş dosya dahil) `current`'ta `StateError`, `watchCurrent`'ta hata verirdi.
- Testler: `saklanmış dosya yeniden doğrulanmaz: güncel kuralların reddettiği kayıt da açılır` (`https://ornek`, boş özet, bilinmeyen `strength`/`verdict`; `current`, `watchCurrent` ve K3 çalışır), `karardan sonra bekleyen dosya kabul edilemez` (`BriefStateError`, `expired`), `watchCurrent: ret akışa gerekçeyle düşer`; `test/domain/brief/brief_decoding_test.dart` (3 test: geçerli dosyada `parseBrief` ile aynı model, kural dışı değerler ve yedekler, yanlış türler).
- `watchCurrent` ret sonrası yeniden yayıyor (ret `suggestions` satırını aynı transaction'da güncellediği için; `events`'i `readsFrom`'a eklemek gerekmedi). Test ilk çalıştırmada geçti.
- RED: `saklanmış dosya…` testi `Bad state: stored brief eski does not parse: BriefInvalid([...])` ile düştü. GREEN: `flutter test test/data test/domain/brief` 142 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 248 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.

Görev 4 ilk commit: feat(mobile-data): brief repository, real K3 and brief expiry on decision.

Görev 4 çıktıları:
- `domain/brief/brief_repository.dart`: `BriefStatus` (`dbValue`, `fromDb`), `ImportVia` (`source` = `agent:unknown via <yol>`, `fromSource`), `BriefRecord` (`via` kaynak metninden, `rejectReason` `brief.rejected` olayından), `sealed SubmitResult` (`Submitted(suggestionId, ideaId)`, `SubmitRejected(issues)`), `BriefRepository` arayüzü.
- `domain/ideas/idea_errors.dart`: `BriefStateError(suggestionId, BriefStatus status)`.
- `data/brief/drift_brief_repository.dart`: `DriftBriefRepository`. `submit`: `parseBrief` → (transaction içinde) sahibin araştırmadaki fikirleri → `validateBrief` → aynı fikrin bekleyenleri `expired`, `pending` satır (`payload` = `jsonEncode(brief.toJson())`), `brief.submitted {suggestionId, source}` `actor 'agent'`. `accept`/`reject`: `UPDATE ... WHERE status = 'pending'` (0 satır → `BriefStateError` okunan durumla), olay `actor 'user'`; `reject` kırpılmış gerekçe ister (`ValidationError(IdeaField.reason)`). `current`/`watchCurrent`: `ideas` ile birleştirilmiş tek sorgu, `created_at >= research_started_at` (null ise hepsi), `created_at DESC, rowid DESC`; akış `suggestions` ve `ideas` değişince yeniden yayar. Ortak `expirePendingBriefs(db, userId, ideaId, at)` çağıranın transaction'ında çalışır.
- `data/ideas/drift_idea_repository.dart`: `decide` Go için `canDecideGo(await _hasAcceptedBrief(idea), …)` (bu turda `accepted` dosya; web `hasAcceptedBrief` ile aynı); her kararda aynı transaction'da `expirePendingBriefs`. M1'deki iki "M2" yorumu silindi.
- Testler: `test/data/brief/brief_repository_test.dart` (web `briefs.test.ts`'in dokuz durumu aynı adlarla + dört ek durum), `idea_repository_test.dart`'a `kabul edilmiş dosya varken go istisnasız geçer`. `decide go: dosya yoksa K3…` değişmedi.
- RED: `flutter test test/data` iki test dosyası yüklenemedi (`drift_brief_repository.dart`, `brief_repository.dart` yok). GREEN: `flutter test test/data` 42 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 242 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- `web-farklari.md`'ye iki satır: dosya kaynağı (`agent:unknown via …`), güncel dosyada tur kuralı ve kayıtla gelen ret gerekçesi.
- Yeni paket yok.

Görev 3 bitti (fix(mobile-domain): source url host spoofing and whatwg parity).

Görev 3 inceleme düzeltmesi 1:
- `source_url.dart`: `\` geçen link reddedilir; `sourceHost` yetki kısmını `/ ? # \` ile bitirir (`https://evil.com\@good.com` → etiket `evil.com`, tarayıcının açtığı site). `isFullHttpUrl` ayrıca WHATWG yasak alan adı karakterlerini (`%` dahil) ve 65535'ten büyük ya da rakam olmayan portu reddeder; köşeli parantezli (IPv6) adres reddedilir.
- Karşılaştırma: inceleyicinin 25 durumu + 20 ek durum Node `new URL` + web `isFullHttpUrl` ile yan yana çalıştırıldı; mobilin kabul edip web'in reddettiği durum yok. Kalan farklar yalnız mobilin daha sıkı olduğu durumlar (`web-farklari.md` satırı güncellendi).
- RED: `flutter test test/domain/brief/source_url_test.dart` 15 test düştü (ör. `sourceLabel https://evil.com\@good.com → evil.com`, `isFullHttpUrl https://a.com:99999 → false`). GREEN: `flutter test test/domain/brief` 94 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 228 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.

Görev 3 çıktıları (`mobile/lib/domain/brief/`, saf Dart):
- `research_brief.dart`: `ResearchBrief` ve alt değer sınıfları (değer eşitliği, `toJson`; `pricing` yoksa anahtar yazılmaz), `Strength`, `TrendDirection`, `BriefVerdict` (`no_go`), `Confidence` (her birinde `json` değeri).
- `brief_validation.dart`: `BriefIssue`, `sealed BriefParse` (`BriefParsed`, `BriefInvalid`), `parseBrief` (bütün hataları zod alan sırasıyla toplar; bilinmeyen alanlar atılır), `validateBrief` (web'le aynı iki kural ve sıra). Mesajlar sabit olarak dışa açık (`msgSourceUrl` …).
- `source_url.dart`: `isFullHttpUrl`, `sourceHost`, `sourceLabel(url, fallback:)`. Web'in altı kaynak linki durumu ve `javascript:`/`data:` aynı sonucu veriyor; A10 korunuyor (`https://a.` geçer), A11 mobilde kapandı (`şikayetvar.com`).
- `brief_extraction.dart`: `maxBriefBytes`, `sealed Extraction`, `extractBriefJson` (BOM → bayt sınırı → boş → düz JSON ya da ilk ```` ```json ```` bloğu).
- `research_prompt.dart`: `ResearchPromptInput`, `buildResearchPrompt` (tek geçişte doldurma; değerdeki `{{…}}` yeniden doldurulmaz), `utcDay`.
- Testler `mobile/test/domain/brief/` (71 test): web `brief.test.ts`'in 15 durumu aynı adlarla (`skill iskeleti şemayla uyumlu` Görev 5'te), brifteki dört ek test, özel mesajların birebirliği, kaynak linki/etiket tabloları, içe alma tablosu ve 1 MB sınırı, istem testleri. SKILL.md §6 iskeletinin ayrıştığı geçici bir testle doğrulandı (test commit edilmedi; Görev 5'in işi).
- RED: dört test dosyası derlenemedi (`brief_validation.dart`, `source_url.dart`, `brief_extraction.dart`, `research_prompt.dart` yok; ör. `Error: Method not found: 'isFullHttpUrl'`). GREEN: `flutter test test/domain/brief` 71 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 205 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- `docs/flutter/web-farklari.md`'ye dört satır: Türkçe tür/eksik alan hataları, kaynak linki ayrıştırma, A11 Unicode etiket, ```` ```json ```` bloğundan içe alma.
- Yeni paket yok (`meta`, `collection` zaten vardı).

Görev 2 bitti (fix(mobile-ui): figma rule sheet copy, park line, unified action errors).

Görev 2 çıktıları (A19, A20):
- Kural sayfası Figma'ya geçti: K kod etiketi yok, başlık durumu söylüyor, gövde tek paragraf (`ruleK1..K5Title/Body`, `ruleK5TitleNoEvidence`; `ruleK*Why` ve `ruleK1Researching` silindi; `ruleGoToResearching` yerine `ruleGoToIdea` = "Fikre git"). K1'de ilgili fikir kutuda (başlık + chevron, dokununca fikre gider), altında "Fikre git". Gerekçe alanı açık gelir; "Gerekçeyle aş" boşken pasif. `ruleWhy` kalktı, yerine `ruleBody`; `violationMessage` (web'le birebir) kaldı.
- A10: Park kartında etiket yalnız "Park", altında ayrı satır `revisitLine` ("Yeniden bak: 12 Ocak 2027", `utcDate`). `revisitOn` detay ekranındaki karar kartında duruyor.
- `presentation/common/action_error.dart`: `sealed ActionIssue` (`StaleIssue`, `NotFoundIssue`, `UnexpectedIssue(code)`) ve `mapActionError(Object, {code})`. Detay (`idea_actions.dart` `_guard`, `idea_detail_screen.dart`), karar ve yakalama ekranları bu tek eşlemeyi kullanır; `Error` türleri artık yakalanır. Eski `IdeaActionIssue`/`FailedIssue` kaldırıldı.
- Karar ekranı: `NotFoundError` artık `/fikirler`'e gider (bayat uyarısı değil); beklenmeyen hata `LoadFailure` + "Yenile". Yakalama sayfası: beklenmeyen hata `LoadFailure` + "Yenile" (yazı korunur), bayat `StaleNotice`, bulunamadı `/fikirler`.
- `nowProvider` (`idea_providers.dart`): `StreamController` + `Timer.periodic` + `WidgetsBindingObserver`; `AppLifecycleState.resumed` hemen yeni değer yayar.
- `tool/audit.sh`: `report KURAL komut...` komutu kendisi çalıştırır; çıkış kodu 2 ise "denetim komutu hata verdi: <kural>" yazıp 1 ile çıkar (süzgeçli üç denetim `filtered` ile aynı güvenceyi verir). Elle doğrulama: geçici bozuk desen (`grep -n "[android" ...` ve `-rn "[Duration"`) → "denetim komutu hata verdi: §14.1 ağ: ..." / "§10.2 hareket: ..." ve çıkış 1; geçici `print(` dosyası → "BULGU VAR", çıkış 1; gerçek betik "Denetim: temiz", çıkış 0. §9.2 renk deseni M1 raporundaki öneriyle güncellendi (`(^|[^A-Za-z_])Colors\.|CupertinoColors\.`; `Colors.red` ve `CupertinoColors.red` yakalanıyor, `AppColors.` yakalanmıyor).
- `docs/flutter/web-farklari.md` oluşturuldu (kural sayfası metinleri, A10 Park satırı).
- Golden'lar yenilendi: `A4.png`, `C2-K1.png`, `C2-K3.png`, `C2-K5.png`, `A10.png` (diğerleri bayt bayt aynı). Kural sayfası golden'larında metin imleci/odak titremesini önlemek için ekran çekmeden önce odak bırakılıyor.
- RED: yeni testler derlenemedi (eksik `action_error.dart`, `ruleBody`, `revisitLine`, `ruleGoToIdea`); derleme sorunu dışında gerçek davranış kırmızısı: `nowProvider ön plana dönüşte yeni değer yayar` (`idea_providers_test.dart` satır 32 beklentisi tutmadı: ön plana dönüşte değer yenilenmedi). GREEN: `flutter test` 134 test geçti.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 134 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- Yeni paket yok.

Görev 2 tasarım farkları (golden ↔ `docs/flutter/ekranlar/`, 1× ölçü):

| Ekran | Fark | Neden |
|---|---|---|
| A4 | K kod etiketi yok; başlık ve gövde Figma metni. Gerekçe alanı açık, "Gerekçeyle aş" pasif; sayfa üst kenarı Figma'dan yüksek (alan açık olduğu için) | Mimar kararı (M1 sorusu); gerekçe alanı brif |
| C2 K1 | İlgili fikir kutuda ve "Fikre git" Figma'daki gibi; Figma'daki ayrı "Gerekçeyle aş" düğmesi yerine alt satırda "Bekle / Gerekçeyle aş" ve açık gerekçe alanı; telefon ekranında alt sayfa | Brif; tek alt sayfa kalıbı (A4 ile aynı) |
| C2 K3 | Başlık ve gövde Figma metni; "Araştırmaya dön" yok (Görev 5-6'da A5 ile gelir); alt sayfa | Brif; ekran sonraki görevde |
| C2 K5 | Başlık ve gövde Figma metni ("8 gündür"); ilgili proje kutusu ve "Projeye git" yok (M3); bileşen düzeyinde, arka plan boş | Proje ekranı M3'te |
| C2 K2 | Gövde brifteki metin: "Yeni proje için birini duraklat. Üçüncü proje ilk ikisini yavaşlatır." (Figma: "Go kararı kaydedilir, fikir sırada bekler. Yer açmak için bir projeyi duraklat."). K2 sayfası için golden yok (proje ekranı M3) | Plan zorunlu kıldığı metin; Figma metni davranışla (Go sonrası fikir sırada bekler) örtüşüyor |
| A10 | Park kartında etiket "Park", altında ayrı "Yeniden bak: 12 Ocak 2027" satırı (Figma "Park · 12 Oca'da yeniden bak" tek etiket) | Brif; kısa ay adı üretilmedi (TASARIM "Metin farkları") |

Görev 1 çıktıları:
- `mobile/build.yaml`: `drift_dev` seçenekleri (`databases: founder_os: lib/data/db/app_database.dart`, `schema_dir: drift_schemas/`, `test_dir: test/drift/`).
- v1 anlık görüntüsü `mobile/drift_schemas/founder_os/drift_schema_v1.json` yoluna taşındı (içerik aynı, `git diff -M` %100 yeniden adlandırma); `drift_schema_v2.json` üretildi.
- `schema.drift`: `suggestions` tablosu (`AS SuggestionRow`), web `drizzle/0002_silent_infant_terrible.sql` ile aynı sütunlar, varsayılan (`status` = `pending`), iki yabancı anahtar (`owner_id` → users, `idea_id` → ideas), beş CHECK (`suggestions_kind`, `suggestions_status`, `suggestions_source`, `suggestions_resolved`, `suggestions_target`) ve `suggestions_owner_idea_status_idx`; tarih sütunları `UtcMillisConverter`.
- `app_database.dart`: `schemaVersion` 2; `onUpgrade: stepByStep(from1To2: ...)` bir `transaction` içinde `createTable(suggestions)` (drift'te `IF NOT EXISTS`) ve `CREATE INDEX IF NOT EXISTS suggestions_owner_idea_status_idx ...`; `onCreate` ve `beforeOpen` aynı. Adım yeniden çalışırsa hata vermez (inceleme düzeltmesi 1).
- Testler: `test/drift/founder_os/migration_test.dart` (üretilen şema doğrulaması, doldurulmuş veri bütünlüğü testi, dosya üzerinde `v1 → v2: fikir, karar ve olaylar korunur` ve `v2 açılışı ikinci kez geçiş çalıştırmaz`); `test/data/db/schema_test.dart`'a `suggestions: hedefsiz ve "pending" iken çözülmüş kayıt reddedilir` `suggestions: hem fikir hem proje hedefli kayıt reddedilir` ve `suggestions reddeder: bilinmeyen tür / bilinmeyen durum / yalnız boşluk kaynak`; geçiş testine `yarıda kalmış geçiş: tablo ve indeks var, sürüm 1 iken açılır`.
- Doğrulama (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sorun yok; `flutter test` 125 test geçti; `bash tool/audit.sh` "Denetim: temiz"; `flutter build apk --debug` başarılı.
- Yeni paket yok (drift 2.35.4, drift_dev 2.35.3, sqlite3 3.9.2 aynı).

## Plandan sapmalar
- Görev 9: Yedek komutu çalışmadı: telefondaki M1 sürümü release (hata ayıklamaya kapalı), `run-as` "package not debuggable" verdi; `adb backup` hedef SDK 31+ uygulamalarda veriyi almaz. Yerine aynı anahtarla imzalı debug APK `adb install -r` ile kuruldu, uygulama açılmadan (şema geçişi yalnız açılışta çalışır) `adb exec-out run-as com.aktasilyas.founder_os cat app_flutter/founder_os.sqlite` ile kopyalandı, sonra release APK `adb install -r` ile kuruldu. Veritabanı yolu `databases/` değil `app_flutter/founder_os.sqlite`. Yedek: `<kullanıcı klasörü>\founder_os_yedek\founder_os_v1_yedek_2026-11-25.sqlite` (49152 bayt, SHA-1 `cc5c662070f38322d6a343d258c3ceac63e3fb18`, `integrity_check` ok, `user_version` 1); repoya girmez.
- Görev 8: Detay (A3/A5/A7) ve A8'de eylem çubuğu `Scaffold.bottomNavigationBar`'a taşındı: "Dosya kabul edildi" bildirimi gövdedeki çubuğun üstüne açılıp "Karar ver"i örtüyordu (test `tap` uyarısı). A9'da çubuk yerinde kaldı (klavye açıkken "Kararı kaydet" görünür kalmalı); bunun yerine "Karar ver" A9'u açmadan önce açık bildirimi kapatır. Detaydaki `_ActionBar` ortak `IssueActionBar` oldu. `BriefStatusCard` kalktı (yerine `BriefSummaryCard`); `_BriefCardFrame` → `BriefCardFrame(onTap:)`. `acceptBriefFlow`/`rejectBriefFlow` `Future<bool>` döner (başarı; A8 retten sonra kendini kapatır — brifte yok, ret sonrası adımlar kartı detayda). `ShareListener` navigator'ın üstünde olduğu için `router` alır ve kök navigator bağlamını `routerDelegate.navigatorKey`'den okur. A8'e erişim tarihi ve trend yönü eklendi (KAPSAM A8, web). Odak kartında dosya durumu bilinmezken birincil düğme "İncele". Paylaşımda beklenmeyen depo hatası için yeni metin `shareImportFailed`.
- Görev 7: Başarıda brif `context.go('/fikir/<ideaId>')` diyor; `/fikir/:id` kök düzeyde bir yol olduğundan `go` yığını tek sayfaya indirir ve detaydaki geri düğmesi (`context.pop`) düşer. Yerine `openImportedIdea`: zaten o fikrin detayındaysa yerinde kalır, değilse `push` (başka fikrin dosyasında geri, açık olan fikre döner). Pano ve dosya okuma `importBrief`'in önüne `importFromSource(ref, via)` olarak eklendi (vazgeçme `null`); beklenmeyen depo hatası `ImportProblem`'e eklenmedi, sayfada `LoadFailure('brief-import')` gösterilir. Bekleyen/kabul edilmiş dosyada alt çubuk da şimdilik ikincil "Karar ver" (Görev 8 A7 eylemlerini koyar).
- Görev 6 (inceleme düzeltmesi 1): **`receive_sharing_intent` çıkarıldı** (brif ve KURALLAR §6 onu seçiyordu). Neden: gelen dosyayı gönderenin verdiği adla, temizlemeden önbelleğe yazıyordu; `../` içeren ad uygulama verisinin (veritabanı dahil) üzerine yazabilirdi. Yerine `MainActivity.kt`'de bellek içi, 1 MB sınırlı yerel paylaşım hedefi. `AgentBridge` arayüzü korundu; `SharedTooLarge` ve `PickedFileTooLarge` eklendi. Aşağıdaki `compileSdk 37` sapması geri alındı.
- Görev 6 (ilk sürüm, geri alındı): `receive_sharing_intent` 1.9.0 `compileSdk 37` istiyor (`checkDebugAarMetadata`: "Dependency ':receive_sharing_intent' requires … compile against version 37 or later"). `android/app/build.gradle.kts` içinde `compileSdk = 37` yazıldı (yalnız derleme API düzeyi; `targetSdk` ve `minSdk` Flutter varsayılanında: 36 / 24; android-37.0 platformu kurulu). AGP 9.1.0 en fazla 36 öneriyor, derleme geçiyor.
- Görev 6: `file_picker` 13.x'te `withData` parametresi yok; `FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json', 'txt'])` sonra `PlatformFile.readAsBytes()` kullanıldı (aynı sonuç: içerik bellekte, UTF-8 çözülür).
- Görev 6: `pickJsonFile()` dönüş türü `PickedFile?` olduğu için `PickedFileUnreadable` bir istisna (`implements Exception`) olarak gerçeklendi: vazgeçme `null`, okunamayan dosya `throw PickedFileUnreadable(name)`.
- Görev 6: Brifteki sözleşme testine ek olarak `PlatformAgentBridge`'in paylaşım eşlemesi (`shareFromMedia`) birim testlidir (`test/app/`).
- Görev 5: Skill dosyaları CRLF satır sonlu olduğu için (web testi `\r?\n` okur) CRLF korundu; iki kopya bayt bayt aynı. İstem varlığı LF; testler karşılaştırmadan önce CRLF'yi LF'ye çevirir. Skill'in 1. ve 5. bölümü değişti, 6. bölüm ve iskelet değişmedi; web testi `skill iskeleti şemayla uyumlu` çalıştırılmadı (web donduruldu) ama aynı başlık ve iskelet korunduğu için kırılmaz. Skill giriş cümlesinde "yazıp göndermek" "yazıp vermek" oldu (`fos` yok).
- Görev 4: Web `briefs.test.ts`'teki `yeni araştırma turunda…` durumu tur kuralına uyarlandı: "araştırmada değil" iken (yeniden açılmış, havuzda) `current` son turun kabul edilmiş dosyasını verir; yeni tur başlayınca null. Web'in `since` vermeden yaptığı denetim mobilde yok (arayüzde `since` parametresi yok). `submit` araştırmadaki fikirleri transaction içinde okur (web dışarıda okur); doğrulama ile yazma arasında fikir karara bağlanamaz.
- Görev 3: `pricing` anahtarı var ve `null` ise `Metin olmalı` hatası verilir (zod `optional` `null`'ı kabul etmez; web ile aynı). Enum alanında metin olmayan değer de `Şunlardan biri olmalı: …` verir (ayrı tür mesajı yok).
- Görev 3: İstemde ret gerekçesi yalnız boşluksa yok sayılır (satır silinir); gerekçe kırpılarak yazılır. Açıklama boşluktan ibaretse `-`.
- Görev 3: İçe almada blok başlığı ```` ```json ```` ile satır sonu arasında başka metin taşıyabilir; `jsonc` gibi etiketler blok sayılmaz; dil etiketsiz ```` ``` ```` bloğu `NoJsonBlock` verir. Bayt sınırı BOM atıldıktan sonra sayılır (web `fos` BOM'u da sayar; 3 baytlık fark `web-farklari.md`'de).
- Görev 2: `mapActionError(Object error)` imzasına isteğe bağlı adlandırılmış `code` parametresi eklendi (varsayılan `'unexpected'`); brif "çağıranın kodu" dediği halde imza tek argümanlıydı. `UnexpectedIssue(String code, {Object? error})` hata nesnesini debug günlüğü için taşır; eşitlik yalnız `code`'a bakar.
- Görev 2: K1'in ilgili fikir kutusu ve "Fikre git" düğmesi, eski sürümdeki gibi tüm kartlardan sonra değil K1 kartının içinde duruyor (Figma). K1 yokken ya da `onGoToResearching` verilmeyince (karar ekranı) kutu ve düğme çizilmez.
- Görev 2: `audit.sh` §9.2 deseni M1 raporundaki (A19) öneriye çekildi; brif yalnızca çıkış kodu 2 işlemesini istiyordu.
- Görev 1 (inceleme düzeltmesi): Brifteki `await m.createIndex(schema.suggestionsOwnerIdeaStatusIdx)` yerine `customStatement('CREATE INDEX IF NOT EXISTS ...')` ve adımlar `transaction` içinde; üretilen indeks komutu `IF NOT EXISTS` içermediği için yarıda kalan geçiş tekrarında düşüyordu.
- Görev 1: Brif üretilen adım dosyasını `lib/data/db/schema_steps.dart` diye adlandırıyor; `drift_dev make-migrations` (2.35.3) dosyayı veritabanı dosyasının yanına `lib/data/db/app_database.steps.dart` adıyla yazıyor ve bu ad ayarlanamıyor. Üretilen ad korundu (elle yeniden adlandırmak her `make-migrations` çalışmasında dosyayı ikiler).
- Görev 1: Üretilen geçiş testi `AppDatabase(schema.newConnection())` çağırıyor; `AppDatabase` zorunlu `clock` aldığı için testte `AppDatabase(e, clock: FixedClock(t0))` sarmalayıcısı kullanıldı. Üretim kodu değişmedi.

## Sorunlar
- Görev 8: İlk yeşil denemede `kabul` testi "Karar ver"e dokunamadı (`derived an Offset (Offset(195.0, 796.0)) that would not hit test`): SnackBar gövdedeki eylem çubuğunu örtüyordu; çubuk `bottomNavigationBar`'a taşındı (bkz. sapmalar). A8 içerik boyu ilk denemede `maxScrollExtent` ile ölçüldü, tembel liste tahmini yüzünden altta ~125 birim boşluk kaldı; golden artık son bölümün altından ölçülür.
- Görev 7: `rootBundle.loadString` önbelleğe aldığı `Future`'ı önceki testin sahte zamanlayıcı zonunda tamamlanmış olarak verdiği için sonraki widget testinde "Ajana ver" hiç bitmiyordu (`Bad state: No element`, `bridge.shared` boş; test tek başına geçiyordu). Provider `cache: false` ile okur; önbelleği provider tutar.
- Görev 6: `flutter build apk --debug` ilk denemede `receive_sharing_intent` compileSdk 37 hatasıyla düştü (bkz. Plandan sapmalar). `flutter build apk --release` uyarısı: `Expected to find fonts for (packages/cupertino_icons/CupertinoIcons, …)` — bir paketin `CupertinoIcons` başvurusu; derleme başarılı, uygulama bu simgeleri kullanmıyor.
- Görev 5 (inceleme düzeltmesi 1): İstem iskeleti `"ideaId": "<fikir-kimliği>"` taşıyordu; sohbet ajanı bırakırsa içe alma yanıltıcı "Bu fikir araştırmada değil" derdi. `buildResearchPrompt` iskeletteki bu belirteci tek geçişte gerçek kimlikle değiştirir; varlık skill bölümleriyle bayt bayt aynı kaldı. Kapanış cümlesi "ideaId yukarıdaki Fikir kimliği ile aynı olmalı" dedi (yalnız varlıkta). Skill `description` yeni akışa göre güncellendi. Rapor satır sonları CRLF'ye normalleştirildi, Görev 5 sapma satırındaki bozuk kod parçası düzeltildi.
- Görev 5: Yok. (RED: varlık yokken `flutter test test/assets` → `No file or variants found for asset: assets/agent/research_prompt_tr.txt`.)
- Görev 4: Yok.
- Görev 3: Yok.
- Görev 2: Yok. (RED notu için bkz. Kaldığı yer.)
- Görev 2 (inceleme düzeltmesi 1): `audit.sh` yeniden yazılırken §7.6 U+200C komutundaki `printf 'â'` kaçışı bozuk baytlara (mojibake) dönüşmüş, kural sessizce devre dışı kalmıştı; `printf '[%s] %s
'` ve `filtered` içindeki `printf '%s
'` da gerçek satır sonuna dönmüştü. Kaçışlar f125712'deki gibi geri konuldu. Doğrulama: `lib/tmp_zw.dart` içine gerçek U+200C konunca `[§7.6 metinler: U+200C ...] lib/tmp_zw.dart:1:...` ve çıkış 1; dosya silinince "Denetim: temiz", çıkış 0. Ek: geçici `Text('a')` dosyası §7.2 bulgusu veriyor (çıkış 1).
- Görev 1: Yok. (RED aşamasında beklenen hata: `Exception: You've bumped the schema version for your drift database but didn't provide a strategy for schema updates.`)
- Görev 1 (inceleme düzeltmesi): drift 2.35.4 `_runMigrations` önce `onUpgrade`, sonra uygulamanın `beforeOpen`'ını çalıştırır, `PRAGMA user_version`'ı en son ve işlem dışında yazar. `createTable` `IF NOT EXISTS` olduğu için güvenliydi; üretilen `CREATE INDEX` değildi. İndeks yazıldıktan sonra `user_version` yazılana kadar (beforeOpen dahil) bir çökme/hata, her sonraki açılışta `SqliteException(1): ... index suggestions_owner_idea_status_idx already exists` ile veritabanını açılmaz bırakırdı. Düzeltildi; test bu durumu gerçek v1 dosyasıyla kurar.

## Ertelenen bulgular
- Görev 8: A6 açıkken yeni bir hatalı paylaşım gelirse ikinci sayfa üstüne açılır (sayfanın kapanması beklenmez ki sıra tıkanmasın). Navigator 10 karede kurulamazsa paylaşım sonucu gösterilmez (içe alma yazılmış olur; yalnız `debugPrint`). K3'ten dönüş `GoRouter.pop` + gerekirse `push`; derin bağlantıyla açılmış A9'da (altta sayfa yok) yalnız `push` çalışır.
- Görev 7: Odak kartı dosya akışının ilk değeri gelene dek bir an "Araştırma dosyası bekleniyor" ve "Ajana ver" gösterir (detayda bölüm boş bekler). Görev 3'ün kapanmamış blok bulgusu: kesik yanıt brifteki "Metinde JSON bloğu yok…" metnini alır (metin brifte birebir verildi).
- Görev 6: `EXTRA_TEXT` metni boyutça sınırlanmaz (zaten Binder sınırıyla gelir); 1 MB sınırını `extractBriefJson` uygular. `SharedTooLarge`/`PickedFileTooLarge` arayüzde `extractBriefJson`'ın boyut hatasıyla aynı metne eşlenmeli (Görev 7-8). `resetShare` yalnız soğuk başlangıç paylaşımını siler; akıştan gelenler bir kez teslim edilir.
- Görev 5: Yok.
- Görev 4: Yok. (İlk rapordaki "saklı dosya ayrışmazsa `StateError`" bulgusu inceleme düzeltmesi 1'de kapatıldı: saklı dosya gevşek okunur.)
- Görev 3: Kapanmamış ```` ```json ```` bloğu (ajan yanıtı yarıda kesilmiş) `NoJsonBlock` verir; arayüz metni bunu "blok bulunamadı" diye söyleyecekse kesik yanıt için yanıltıcı olabilir (Görev 7 metni).
- Görev 2: Karar ve yakalama ekranlarında `NotFoundIssue` → `/fikirler` yolu için widget testi yok (`context.go` için yönlendirici gerekir); eşleme `action_error_test.dart` ile, yönlendirme kodu elle incelemeyle doğrulandı.
- Görev 1: Yok. (İlk raporda yazılan yarıda kalan geçiş riski yanlış yeri gösteriyordu ve ertelenmedi; düzeltildi, bkz. Sorunlar.)

## İlyas'tan beklenen
- Güncelleme yapıldı (25 Kasım 09:52; yedek ve yol için bkz. Plandan sapmalar, Görev 9). Uygulama açıldı, M1 verisi yerinde.
- Kabul listesi:
  1. Güncellemeden sonra M1'deki fikirler duruyor mu?
  2. Araştırmadaki gerçek bir fikirde "Ajana ver" → telefondaki Claude uygulamasını seç; istem eksiksiz geldi mi?
  3. Claude yanıtını bitirince yanıtı kopyala, Founder OS'ta "İçe aktar → Panodan yapıştır". Doğrulama hatası çıkarsa "Hataları kopyala" ile Claude'a geri ver; kaç turda geçti?
  4. Aynı yanıtı bir kez de "Paylaş → Founder OS" ile dene.
  5. Dosya kartını ve tam dosyayı incele; kaynak çiplerinden birini aç. Gereksiz ya da eksik bölüm var mı?
  6. Dosyayı kabul et ve kendi gerekçenle karar ver. Go seçtiysen kural sayfası çıkmamalı.
  7. Notlar (A9): toplam süre, doğrulama turu sayısı, işe yaramayan bölüm.
- Paylaşım hedefi cihaz kontrolleri:
  - Drive/Dosyalar/Gmail'den bir .json/.md paylaşmak içe aktarır.
  - Son Uygulamalar'dan yeniden açmak tekrar içe aktarmaz.
  - Uygulama kapalıyken (soğuk başlangıç) yapılan paylaşım kaybolmaz.
  - Ek (Görev 6): kendi `file://` ve `content://com.aktasilyas.founder_os.flutter.share_provider/…` paylaşımı "okunamaz" vermeli.
- Görev 8: Yok. (Paylaşım hedefi ve dış tarayıcı cihazda Görev 9'da.)
- Görev 7: Yok.
- Görev 6: Yok. (`launchMode` `singleTask` oldu; telefona güncelleme yalnızca `adb install -r` ile.)
- Görev 5: Yok.
- Görev 4: Yok.
- Görev 3: Yok.
- Görev 2: Yok. (Telefona güncelleme yalnızca `adb install -r` ile.)
- Görev 1: Yok. (Telefona güncelleme yalnızca `adb install -r` ile yapılır; v1 veriler korunur.)

## Mimara sorular
- Görev 8: A5, A7 ve A8'de Figma'daki "⋯" menüsünün içeriği tanımlı değil; ne içersin (ör. "Dosyayı yeniden içe aktar", "Kaynakları kopyala")? Şimdilik çizilmedi. Figma A7 üç rakipten ikisini gösteriyor; brif üç diyor (üç uygulandı).
- Görev 7: A5 Figma çerçevesinde önem kartı ve geçmiş yok; M1'den kalan bu iki öğe araştırmadaki fikirde kaldırılsın mı? (Şimdilik kartın altında duruyor.)
- Görev 6: Yok. (`compileSdk 37` sorusu paket çıkarılınca kalktı.)
- Görev 5: Yok.
- Görev 4: Yok.
- Görev 3: Yok.
- Görev 2: K2 kural sayfası gövdesi Figma C2'den farklı (plan metni uygulandı, yukarıdaki tabloda). Figma metni "Go kararı kaydedilir, fikir sırada bekler. Yer açmak için bir projeyi duraklat." K2 yalnız Go kararında çıkar ve Figma metni o akışı anlatıyor; Figma metnine geçilsin mi (`ruleK2Body`)?
- Görev 1: Yok.
