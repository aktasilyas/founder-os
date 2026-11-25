# K4 yeniden tasarım ve ofis — rapor

## Durum
Bitti — İlyas'ın kabulünü bekliyor. Görev 1-7 commit'li ve push edildi. "Alışveriş Listesi" projesi birleştirme kapısında; **birleştirme kararı verilmedi, İlyas'ın**.

## Kaldığı yer
- Son biten görev: Görev 7 (`docs(mobile): K4 device run`).
- Sıradaki görev: yok (İlyas'ın kabulü ve "Alışveriş Listesi" birleştirme kararı).
- Yarım kalan iş: yok.

## Görev notları

### Görev 1
- Kırmızı: yeni testler `IJobStore.LastActivityAsync` olmadığı için derlenmedi (CS1061); ardından uygulama.
- Yeşil: `dotnet test` 414 geçti, 0 başarısız; `dotnet format --verify-no-changes` ve `dotnet build -warnaserror` temiz.
- `lastActivity`: `IJobStore.LastActivityAsync(projectId)`; `message` dışındaki son olay (`events.rowid` sırası), işin aşamasıyla; proje özeti ve ayrıntısında, olay yoksa `null`.
- `GET /api/health` artık `activeProjectLimit` döner (`ProjectLimits.MaxActiveProjects`). Kimlik çakışması `409` yanıtına `rule: "projectIdTaken"` eklendi (iki yerde: ön denetim ve yazma çakışması).
- K2b'den ertelenen bulgu kapandı: `SaveWipAsync` artık `main`'e dönmez; düşen, iptal edilen ve köprü yeniden başlarken yarıda kalan `develop` işinde wip dalda saklanır ve dalda kalınır. `develop` retry'ı yeni dalı `git switch -c <yeni> main` ile yine `main`'den açar. Gerçek git testi: dalda `.gitignore` + yok sayılan dosya, çıkış kodu 1, ağaç temiz, ardından retry yeni dalda `Done`; yeni dalda eski dalın yarım işi yok.
- Üç mevcut test (başarısız develop, iptal, açılışta yarıda kalan) "dalda kalır" olarak güncellendi.
- Not: yerel köprü süreci Debug çıktısını kilitlediği için kapılar `-c Release` ile koşuldu.

### Görev 2
- Kırmızı: yeni test dosyaları (`stage_progress`, `activity_text`, `doc_summary`, `feed_highlights`, `office_state`) ve güncellenen `team_board`/`team_decoding` testleri, olmayan kütüphaneler ve `MemberState.queued`/`lastActivity` yüzünden yüklenemedi (7 dosya "loading" hatası).
- Yeşil: `flutter test` 725 geçti, 0 başarısız; `dart format`, `flutter analyze` (0), `tool/audit.sh` (temiz), `flutter build apk --debug` ve domain saflık denetimi temiz.
- `ActivityText` kind + arg'a ek olarak `tense` taşır (şimdiki zamanı l10n kurabilsin diye) ve `muted` (reddedilen komut) verir. Ham metin 80 karakteri aşmaz, boş dönmez (boşsa `…`). `message`/`error` ilk dolu satır; `result` yalnız araştırma, kapsam, geliştirme ve incelemede `stageFinished` (arg aşama adı), diğerinde ham. Kullanıcı kararı kapıyı olayın aşamasından türetir (`scope` → `kapsam`, `review` → `birlestirme`).
- `kopru` doğrulama satırları aşama bakmadan metinle tanınır; `pub get: başarısız` için tablo satırı olmadığından ham kalır. Komut sınıflaması `flutter`/`dart` ile başlayan komutlara bakar; `PowerShell` aracı `Bash` gibi ele alınır; `commandRun` arg'ı ilk 40 karakterdir (üç nokta yok, sunum ekler).
- `stageProgress`: `merged` için `done` 6, `current` 5; bilinmeyen aşama ilk parça ve `captionKey = 'unknown'`; bilinmeyen evre `working` gibi çizilir (evre olduğu gibi döner).
- Belge özetleri: başlık eşleşmesi düzeyden, büyük-küçük harften (Türkçe `İ`/`I` elle eşlenir), `##Öneri`, `## Öneri:` ve kalın yazıdan bağımsız; bölüm aynı ya da üst düzeyli sonraki başlıkta biter, alt başlıklar bölümün içindedir ama madde olmaz (inceleyicinin `### Kritik` altındaki bulgusu kaybolmasın diye). Öneri ve hüküm önce kendi bölümünde, bulunamazsa belgenin her yerinde aranır. Bölüm madde işaretliyse maddeler, değilse dolu satırlar alınır.
- `feedHighlights`: koşan işin (`running`) `kopru` olmayan son `tool` olayı, her `result`/`error`, `kullanici` durumları ve `kopru` `tool` satırları; globalId'ye göre tekilleştirilir, yeni → eski. `kullanici` "İptal edildi." durumu da öne çıkar (ham metinle).
- `officeState`: poz tablosu aynen; `queued` ve iş yok `done`. Ruh hali projenin evresi ve son işinin aşamasından: `working` + rol aşaması → `agentWorking`, `verify`/`merge` → `bridgeWorking`, `awaitingDecision`, `failed` → `stuck` (takılan iş köprününse `activeRole` null), `stopped`/`merged`/işi olmayan → `idle`. `focusProjectId`: arşivlenmişler sayılmaz, etkinlik `lastEventAt ?? createdAt`, eşitlikte küçük kimlik.
- `lastActivity`: `TeamLastActivity` (`team_project.dart`) ve `team_decoding.dart`'ta toleranslı çözümleme: yok, `null` ya da bozuk değer `null` olur (eski köprü ve liste düşmez). Sağlık/`activeProjectLimit` çözümü bu görevde yok (Görev 4/6).
- `MemberState` yeniden biçimlendi: `done, working, queued, stuck, awaitingYou`. `rejected` → `done`, `waitingGate` → `awaitingYou`, `failed`/`cancelled` → `stuck`, iş yok ve `queued` → `queued`. `lastJobOfStage` (eski `_lastJob`) `team_board.dart`'tan açıldı. Sunum yalnız derlensin diye uyarlandı (`awaitingYou` K3'teki gibi tamam simgesi); Görev 5 bu widget'ı yeniden yazar.
- Değiştirilen test (silinen yok): `team_board_test` durum adları ve iki beklenti (kapıda bekleyen `awaitingYou`, reddedilen `done`); `project_detail_screen_test` "reddedilen kapı" testi artık "reddedildi" etiketini beklemez (`findsNothing`), çünkü reddedilen rol `done` sayılıyor. `teamMemberRejected` l10n anahtarı kullanılmaz kaldı; Görev 3/5 temizler.
- İnceleme düzeltmeleri (aynı görevde, önce kırmızı 4 test): çitli kod bloğundaki `#` satırı başlık sayılmaz (çit satırları ve bloğun içi bölümde düz satırdır), büyük/küçük karşılaştırmada `I`, `İ`, `ı` hepsi `i` sayılır, `commandRun` argümanı boşluk daraltıldıktan sonra 40 karakter alınır.

### Görev 3
- Kırmızı: dört yeni test dosyası (`activity_l10n`, `agent_avatar`, `stage_segments`, `phase_tag`) olmayan kütüphaneler yüzünden yüklenemedi (4 dosya "loading" hatası).
- Yeşil: `flutter test` 781 geçti, 0 başarısız; `dart format`, `flutter analyze` (0), `tool/audit.sh` (temiz), `flutter build apk --debug` temiz. Golden `test/goldens/D-parcalar.png` (`office_parts_golden_test.dart`) üretildi ve görüldü: yedi ajan x dört boyut + soluk, beş evrede aşama çubuğu, beş etiket (liste ve detay).
- Varlıklar: `docs/flutter/ofis/parcalar/` içindeki 21 PNG değiştirilmeden `mobile/assets/office/` altına kopyalandı; `pubspec.yaml` `assets/office/` eklendi.
- `AgentAvatar`: görsel `ResizeImage` ile cihaz yoğunluğuna göre küçültülüyor; yüklenemezse (`errorBuilder`) baş harfe düşer, zemin rengi korunur. Ölçüler (`AppStageBar`, `AppAvatar`) `app_metrics.dart`'a eklendi; yeni renk ya da yazı stili yok.
- Kullanıcı baş harfleri: Fikirler ekranında profil dairesi yok (kodda "Ad M1'de hep boş: avatar yok" notu), paylaşılacak bir kaynak bulunamadı. `AgentAvatar` isteğe bağlı `userInitials` alır; verilmezse "Sen" adının ilk harfi ("S"). Fikirler kodu değiştirilmedi.
- `StageSegments` `showCaption` bayrağı ekledi (yazı kartın alt satırında ayrıca verilecekse kapatılır; D2 için); varsayılan açık. Bilinmeyen evre `working` gibi çizilir (Görev 2 ile aynı).
- `PhaseTag` + `phaseTagFor` (`team_text.dart`): listede aşama adı ya da "Kapsam kararı"/"Birleştirme kararı" (kapı bilinmiyorsa "Kararını bekliyor"), detayda mevcut `phaseTag`.
- `activitySentence`: `role` verilirse cümlenin ilk harfi Türkçe kurallarla küçülür (`I`→`ı`, `İ`→`i`); cümle dosya adıyla başlıyorsa (okudu/yazdı/düzenledi) dosya adına dokunulmaz; ham metinde ikinci harf de büyükse (kısaltma) dokunulmaz. Şimdiki zaman yalnız `tool` satırlarında ayrışır; `result`, `gate`, kullanıcı kararı, doğrulama satırları ve `denied` iki zamanda aynı metni verir.
- `commandRun` argümanı tam 40 karaktere ulaştıysa kısaltılmış olabilir diye sonuna "…" eklenir (domain kısaltıldığını bildirmiyor).
- `teamMemberRejected` l10n anahtarı silindi; `project_detail_screen_test` içindeki ona bağlı `findsNothing` beklentisi (Görev 2'den kalan) çıkarıldı.
- Yeni metin (D-EKRANLAR'da olmayan): `teamStageCaption` ("{n}/6 · {stage}") ve `teamStageSemantics` ("Aşama {n}/6: {stage}") D-EKRANLAR'daki biçimin anahtarlarıdır; `activityTruncated` ("{command}…"), `activityWithRole` ("{role} {sentence}") yalnız birleştirme kalıbıdır. ActivityKind'a plan listesinde olmayan bir değer eklendi (köprünün paket satırı ayrı metin istiyor): `packagesVerified` ("Paketler indirildi", iki zamanda aynı); ajanın `flutter pub` komutu `packagesFetched` ("Paketleri indirdi"/"indiriyor") kalır. Kullanıcı baş harfleri varsayılan "S": Fikirler ekranında profil kaynağı yok.

### Görev 4
- Kırmızı: yeni testler derlenmedi (`activeProjectCount`, `defaultActiveProjectLimit`, `activeProjectLimit`, `projectsActive`, `projectsGroup*`, `newProjectIntro`, `newProjectStarts` yok): 4 dosya "loading" hatası (`team_project_test`, `http_team_gateway_test`, `projects_screen_test`, `new_project_sheet_test`).
- Yeşil: `flutter test` 795 geçti, 0 başarısız; `dart format`, `flutter analyze` (0), `tool/audit.sh` (temiz), `flutter build apk --debug` temiz. Golden'lar `D2`, `D2-bos`, `D2-ulasilamadi`, `D8`, `D8-sinir` üretildi, tek tek açılıp D görüntüleriyle karşılaştırıldı.
- Köprünün sınırı: `TeamGateway.activeProjectLimit()` (`/api/health` yanıtındaki `activeProjectLimit`; belirteçsiz GET). Eski köprü, bozuk ya da sıfır sayı, ağ hatası, 200 dışı yanıt, adres yok: null. `health()` bool olarak aynen kaldı. Varsayılan `defaultActiveProjectLimit = 2` (`team_project.dart`) yalnız null'da kullanılır; `activeProjectLimitProvider` (autoDispose) bunu uygular. "Aktif n": `activeProjectCount` (çalışıyor, karar bekliyor, takıldı).
- Gruplar: Kararını bekleyen, Takıldı, Çalışıyor, Tamamlanan (birleştirilen ve durdurulan); boş grup çizilmez; her grupta sayı etiketi. Evresi `unknown` olan proje "Çalışıyor" grubuna girer (D-EKRANLAR söylemiyor; sayıya katılmaz).
- Kart: ad + `PhaseTag`; son durum satırı = `AgentAvatar` 24 + `activitySentence(role:)` (süren projede şimdiki zaman; reddedilen komut `textMuted`); aşama çubuğu `showCaption: false`; alt satır solda "n/6 · Aşama", sağda `agoText`. `lastActivity` yoksa (eski köprü) avatarsız, fikir tek satır (K3'te iki satırdı). `stageFromKey` `team_text.dart`'a taşındı (`StageSegments` de kullanır).
- Artı düğmesi başlıktan kalktı (D2'de yok); listenin sonunda ikincil "Yeni proje", boş listede birincil. Başlıkta "Aktif n/m" etiketi (`research` tonu) yalnız liste yüklenince.
- D8: açıklama, "Ad"/"Fikir" etiketleri alanın üstünde (ekran okuyucu için `Semantics(label)`), alan iç boşluğu 14, dört avatar 26 (2 dp `bgCard` kenar, -6) + "Araştırmacı hemen başlayacak". "Vazgeç" düğmesi sayfadan kalktı (görüntüde yok; kapatma perde ya da geri). K3 davranışları aynen: hata eşlemeleri, çift dokunma koruması, kimlik türetme, sınır sayfası.
- Çakışma yalnız `rule == "projectIdTaken"` ile tanınır; ileti metnine bakılmaz. Aynı iletiyi kodsuz taşıyan ret artık yeniden denenmez, alan altında gösterilir (testle).
- K3'ten ertelenen iki bulgu kapandı: (1) istek sayfa kapatıldıktan sonra başarılı olursa liste ve sınır `ProviderContainer` üzerinden yenilenir (testle: `createGate` ile sayfa istek sürerken kapatılır); (2) çakışma `rule` koduyla tanınır.
- Yeni metin (D-EKRANLAR'da olmayan): yok; yeni anahtarların hepsi D2/D8 metinleridir (`projectsActive`, `projectsGroup*`, `newProjectIntro`, `newProjectStarts`). `projectSubtitle` anahtarı kullanılmaz kaldığı için silindi. Yeni ölçüler `app_metrics.dart`: `AppSpacing.group/fieldPadding` (14), `AppAvatar.card/stack/stackBorder/stackOverlap`; yeni renk ya da yazı stili yok. D2 bölüm başlığı 15/20 yerine mevcut `cardTitle` (15/21), D8 başlığı 20/26 yerine `titleL` (20/28).
- Silinen test: yok. Yeniden yazılan K3 testleri: "liste P1 sırasıyla" (dört grup testine), "her evre için etiket" (liste metinleriyle), "alt satır" (aşama yazısı ve zaman ayrı), "fikir en çok 2 satır" (fikir yalnız etkinlik yokken, tek satır), "artı düğmesi" (listenin sonundaki düğme). Silinen golden: `P1`, `P1-bos`, `P1-ulasilamadi`, `P2`, `P2-sinir`.
- Golden'da avatar görselleri gerçek zamanda çözüldüğü için `_decodeImages` (precache) eklendi; yoksa boş daire çıkıyordu.
- Ek test: metin ölçeği 2.0'da liste ve sayfa taşmaz.
- İnceleme düzeltmesi: `working` evredeki kartın sağ zamanı "şimdi" (`teamNow`), diğer evreler `agoText`; D8 avatar yığını ile yazı arası `AppSpacing.s`. D2 ve D8 golden'ları yenilendi.

### Görev 5
- Kırmızı: yeni ve yeniden yazılan testler (`project_detail_screen_test`, yeni `all_steps_screen_test`, `document_screen_test`) ve l10n değişikliği yüzünden `flutter test test/presentation/team` `+69 -6`: 6 dosya "loading" hatası (`AllStepsScreen`, `TeamStrip`, `HighlightRow`, `ProjectDocument.agent/stage/...` yok; eski widget'lar silinen anahtarları kullanıyordu).
- Yeşil: `flutter test` 827 geçti, 0 başarısız; `dart format`, `flutter analyze` (0), `tool/audit.sh` (temiz), `flutter build apk --debug` temiz. Golden'lar `D3`, `D3-birlestirildi`, `D3-durduruldu`, `D4`, `D4-ozetsiz`, `D5`, `D6`, `D7`, `D10` üretildi, tek tek açılıp D görüntüleriyle karşılaştırıldı (D4/D5'te etiket satırın ortasında kalıyordu; `Flexible` kaldırıldı, yeniden üretildi).
- Yeni dosyalar: `all_steps_screen.dart` (D10, `/proje/:id/adimlar`), `widgets/now_card.dart`, `team_strip.dart`, `decision_card.dart`, `documents_card.dart`, `highlight_feed.dart`. Silinen: `gate_card.dart`, `team_board_card.dart`, `event_feed.dart`. `failure_card.dart`, `document_screen.dart`, `detail_card.dart` (köşe 20, isteğe bağlı zemin ve gölge, `Material` içinde; `TapRow` en az 48 yüksek dokunulabilir satır) yeniden yazıldı. `ProjectDetailNotifier` değişmedi.
- D3: "Şu an" kartı koşan işin rolünden (`stageAgent`: araştırma → araştırmacı … doğrulama ve birleştirme → köprü); etkinlik `currentActivity` (koşan işin köprü dışı son `tool` olayı, `feedHighlights` ile aynı kural), süre = saat − işin `updatedAt`'i ("4 dk", "2 sa", en az "1 dk"). Takım şeridi yalnız `working` (ve kapısız `awaitingDecision` ya da bilinmeyen evre) iken; D4-D6 görüntülerinde yok. "Tüm adımlar (N)": N tüm olay sayısı. Akış kartı en çok 6 satır (`AppTeam.highlights`).
- D4/D5: karar kartı özetleri `scopeSummary`/`mergeSummary`'den; bulunamayan parça çizilmez (başlıksız belge, boş belge, kod bloğu: testli; istisna yok, düğmeler çalışır). "Kapsam belgesinin tamamını oku" yalnız belge doluysa. Doğrulama `false` (son verify kaldı) mevcut "Testler başarısız" metniyle `noGo` tonunda (D-EKRANLAR yalnız geçti/koşulmadı diyor). Birleştirme kapısı: kapı `birlestirme`, kapı adı yoksa işin aşaması `review` (`isMergeGate`).
- Eylem çubuğu: mevcut `IssueActionBar` (A3 çubuğu), iki eşit düğme, aralık 10. "Onayla"/"Birleştir" anahtarı `gate-approve` korundu. "Projeyi durdur" menüdeki "Projeyi kaldır" ile aynı `_archive` (aynı onay sayfası, aynı `archiveProject`). K3 davranışları aynen: çift dokunma koruması, 409 → yeniden okuma, ret gerekçe sayfası, iptal, yeniden bağlanma şeridi, 401.
- Belgeler kartı: sonucu olan aşamalar yeni → eski; alt yazı "Rol · saat" (işin `updatedAt`'i). D7: `ProjectDocument`'e `agent`, `stage`, `projectName`, `writtenAt` eklendi; öneri ya da hüküm etiketi belgenin kendisinden türetilir. Gövde `MarkdownBody` (seçilebilir) beyaz kartta (köşe 24, iç boşluk 18). Tarih: aynı yerel günse "bugün HH:mm", değilse "d MMMM HH:mm" (`format.dart`: `dayTime`, `sameLocalDay`).
- D10: aşamalar son olaylarına göre yeni → eski, her aşamada olaylar yeni → eski; etiket tonu aşamanın son işinden (süren ya da bekleyen `research`, biten `go`, takılan `noGo`, işi yoksa `neutral`). Liste tembel: `SliverMainAxisGroup` + `DecoratedSliver` (gölgeli kart) + `SliverList.builder`. `message`, `result`, `error` satırı D7'yi açar (`documentForEvent`).
- Kaydırma kuralı D10'a taşındı (D3 artık en çok 6 satır) ve yeni → eski sıraya çevrildi: kullanıcı en üstteyse yeni olay üstte görünür; aşağıdaysa çip çıkar, dokununca üste kayar; hiç kaydırılmadıysa çip çıkmaz.
- Yeni metin (D-EKRANLAR'da olmayan): `teamDotPair` ("{first} · {second}", birleştirme kalıbı), `teamDurationMinutes` ("{count} dk"), `teamDurationHours` ("{count} sa"), `documentToday` ("bugün {time}", görüntüden), `documentRecommendationNoGo`/`Unclear` ("Öneri: no-go"/"Öneri: belirsiz") ve `documentVerdictMergeable`/`NeedsFix` ("Hüküm: birleştirilebilir"/"Hüküm: düzeltme gerekli"; görüntüde yalnız "Öneri: go" var); `feedNewEvents` değeri "Yeni olaylar ↓" → "Yeni olaylar ↑" (yeni olaylar artık üstte). Silinen anahtarlar: `teamBoardTitle`, `teamMemberIdle` (yerine `teamMemberQueued`), `gateReadDocument`, `gateViewChange`, `gateTitle`, `gateChiefRecommendation`, `gateReviewerVerdict`, `verifyPassed`, `verifyNotRun`, `failureSeeAll`. ARB'de iki kez tanımlı `retry` anahtarı teke indi (değer aynı).
- Yeni ölçüler: `AppAvatar.step/feed/decision/team/now` (22/28/32/40/44); `AppTeam` artık `highlights` (6) ve `failureLines` (3), K3'ün akış sütun genişlikleri kalktı. Yeni renk ya da yazı stili yok: ad 20/26 yerine `titleL` (20/28), gövde 13/18 yerine `bodySmall` (13/19), D7 paragraf 13/20 yerine `bodySmall`, başlıklar 15/22 yerine `cardTitle` (15/21), takım durumu 10/12 `nav`.
- Test desteği: `team_details.dart` belgeleri rol dosyalarının başlıklarıyla (`scopeDoc`, `reviewDoc`, yeni `developDoc`); `project(idea:)`, `job(at:)`, `scopeGateProject(name:, doc:)`, `mergeGateProject(review:)`, `failedProject(name:)`; takıldı hatası D6 metniyle.
- Silinen test: yok. Yeniden yazılan K3 testleri: "takım kartı dört rolü" (şerit, durum metinleri), "kapsam kapısı" (D4 kartı + "tamamını oku"), "birleştirme kapısı" ve "doğrulama koşulmadı" (D5 etiketleri), "takıldı kartı" (D6; "Yeniden dene" çubukta), "akıştan 401" (yeni başlık), "bağlantı koparsa şerit" (yeni etkinlik cümlesi), "8000 karakter" (fikir de uzun). D10'a taşınan: "akış aşama başlıklarıyla; 200 olay" (tembel liste), "bilinmeyen ajan ve olay türü", "message olayına dokununca İleti", "en alttayken" / "yukarıdayken çip" (yeni → eski sıraya göre "en üstteyken" / "aşağıdayken"). Silinen golden: `P3-calisiyor`, `P3-kapsam-karari`, `P3-birlestirme-karari`, `P3-takildi`, `P3-birlestirildi`, `P4`.
- İnceleme düzeltmesi (`fix(mobile-ui): keep reading position on all steps and even step rows`): D10'da kullanıcı aşağıdayken yeni olay okunan satırların üstüne eklendiği için içerik kayıyordu; artık kareden önceki `maxScrollExtent` kaydedilir, karenin ardından fark kadar `jumpTo` ile okunan yer korunur (çip yine çıkar). Bütün adım satırları en az 48 yüksek (`TapRow.minHeight`), D10 golden'ı yenilendi. Takım şeridinin ekran okuyucu etiketi l10n'dan (`teamDotPair`: "İnceleyici · Sırada"). Kırmızı: 3 test (`Expected: 52.0 (±1.0) Actual: 90.0`, satır yüksekliği `38 ≠ 48`, etiket bulunamadı); yeşil: 829 test, biçim, analiz (0), denetim, debug APK.
- Ek testler: D4/D5 başlıksız ve boş belge (Review Focus 1), öneri etiketi üç değer, belgeler kartı, "Projeyi durdur" onayı ve vazgeç, birleştirildi/durduruldu (eylem çubuğu yok), metin ölçeği 2.0 (D3-D6 ve D10), D7 üst bilgi, öneri, hüküm ve stiller.

### Görev 6
- Kırmızı: yeni ve güncellenen testler (`office_scene_test`, `today_notifier_test`, `today_screen_test`, `settings_screen_test`, `home_shell_test`) yüklenemedi: 5 dosya "loading" hatası (`OfficeScene`, `OfficeLayout`, `TodayNotifier`, `TodayScreen`, `officeIdle`, `settingsMenu` vb. yok).
- Yeşil: `flutter test` 879 geçti, 0 başarısız; `dart format`, `flutter analyze` (0), `tool/audit.sh` (temiz), `flutter build apk --debug` temiz. Golden'lar `D1`, `D1-karar-bekliyor`, `D1-takildi`, `D1-bosta`, `D1-kopru-yok`, `D1-320dp`, `D9`, `D9-ulasilamadi`, `D9-eslesmemis` üretildi, tek tek açılıp D1/D9 görüntüleriyle karşılaştırıldı.
- Yeni dosyalar: `presentation/today/today_screen.dart`, `today_notifier.dart`, `widgets/office_layout.dart`, `office_scene.dart`, `office_status_row.dart`, `pending_decision_card.dart`, `active_project_card.dart`. `/bugun` artık `TodayScreen`; `NotReadyScreen`, `notReady` anahtarı ve `NotReady.png` golden'ı kullanılmaz kaldığı için silindi.
- Sahne: `OfficeLayout` (tablodaki kesirler, `sceneAspect = 286/350`, oda ve karakter ölçüleri) ve `OfficeScene` (`Stack`, `Positioned.fromRect`). Yerler y'ye göre çizilir; `state.desks` içinde olmayan yer boş kalır, `slots` içinde olmayan rol çizilmez, görsel yüklenemezse (`errorBuilder`) yer boş kalır. Balon çalışan karakterin (yoksa kararını bekleyenin) başının üstünde ortalanır, `SingleChildLayoutDelegate` ile sahne içinde 6 birim payla kaydırılır; en çok 0,45 W, tek satır, üç nokta. Baş noktası görselin kesri olarak `OfficeLayout.headX/headTop` (0,37 / 0,29; çizimden ölçüldü).
- Hareket: poz değişimi `AnimatedSwitcher` (`AppMotion.of`, hareketi azalt açıkken 0). Döngü yalnız `Pose.working` karakterde: `AppMotion.officeBob` (1200 ms bir tur) ve `officeBobDistance` (2), `(1 - cos 2πt) / 2` eğrisi; `MediaQuery.disableAnimationsOf` doğruyken durur, sekme gizliyken `TickerMode` saati durdurur. Golden ve ekran testleri hareketi azaltılmış çizer (`pumpAndSettle` takılmasın); döngünün kendisi ayrı testte `pump` ile denetlendi.
- `TodayNotifier` (`NotifierProvider.autoDispose`): yalnız görünürken çalışır. Ekran görünürlüğü `TickerMode.valuesOf(context).enabled` (sekme seçili değilken ya da üstüne opak sayfa itilince kapanır) ve `AppLifecycleListener` (arka planda kapalı) ile verir. Görünürken liste 15 saniyede bir (`todayRefreshInterval`) okunur ve odak projenin akışı açık kalır; gizlenince zamanlayıcı ve akış kapanır, görünür olunca hemen yeniden okunur ve akış son olaydan (`afterGlobalId`) açılır. Odak değişince eski akış kapanır, olaylar sıfırlanır (testte açık akış en çok 1). 401 ve ayarsız köprüde yoklama istek atmaz; sekmeye dönüş, aşağı çekme ya da düğme yeniden dener. Okumalar birleştirilir (uçuştayken gelen istek tek ek okumaya iner).
- Okunan ayrıntılar: odak proje ve karar bekleyen her proje (`getProject`); "Senden beklenen" cümlesindeki öneri kapı işinin belgesinden (`scopeSummary`, `mergeSummary`). Odak projenin ayrıntısı okunamazsa ve önceki yoksa ulaşılamadı iletisi gösterilir. `gate`, `result`, `error` olayı ya da aşama değişimi listeyi yeniden okutur.
- Durum satırı `officeStatusText`: beş hâl D-EKRANLAR tablosundaki gibi; "<Rol> çalışıyor" ve "Köprü çalışıyor" D3'teki `nowWorking` anahtarıyla. Alt yazıdaki etkinlik küçük harfle başlar: `activity_l10n.dart`'a `activityClause` eklendi (aynı Türkçe küçültme kuralları). Köprünün etkinliği koşan işin son `tool` olayı (köprü dahil). Takıldıda hatanın ilk dolu satırı.
- Ekran: başlıkta tarih (`dayHeader`), "Bugün", "Aktif n/m" (D2 ile aynı kaynak). Ofis kartı köşe 24, dokununca odak projenin detayı (yoksa `/projeler`). Odak yokken kartın altında birincil "Yeni proje" (D8'i açar). "Senden beklenen" başlığı + sayı etiketi (`hold`), karar kartı köşe 24 / iç boşluk 18, "Kararı ver" detaya gider. Aktif proje kartları: evresi `working` ya da `failed` olanlar. Köprü ayarsız / 401 / ulaşılamıyor: ofis kartı yerine D2'deki ileti ve düğme ("Ayarlara git" / "Yeniden dene"); "Aktif" etiketi de gizlenir.
- D9: bağlantı durumu kartı (köşe 20, nokta 12) beş hâlde: bağlı (`go`), ulaşılamadı (`noGo`), eşleşmemiş ve belirteç geçersiz (`hold`), eşleşmiş ama denenmemiş (`research`). Bağlı kartında "Bilgisayarın açık · <göreli zaman> denendi"; zaman için `SettingsState.checkedAt` (saat `clockProvider`'dan) eklendi. Köprü kartı: "Adres" etiketi alanın üstünde (ekran okuyucu için `Semantics(label)`), "Eşleştirme" satırı ("Bu telefon eşleştirildi" + "Eşleşti" ya da "Eşleştirilmedi"), "Yeniden eşleştir"/"Eşleştir" ve "Bağlantıyı dene"; altında not. "Eşleşmeyi kaldır" üç nokta menüsünde (yalnız eşleşmişken). K3 davranışları aynen: adres doğrulama ve kaydetme, eşleştirme sayfası, çift dokunma koruması, adres değişince belirtecin silinmesi.
- Yeni ölçüler: `AppDot.status` (10), `AppDot.link` (12), `AppMotion.officeBob/officeBobDistance`; sahne kesirleri `OfficeLayout` içinde. Yeni renk ya da yazı stili yok: durum satırı başlığı 15/21 (`cardTitle`), alt yazı 13/19 (`bodySmall`), balon 11/14 SemiBold (`chip`).
- Yeni metin (D-EKRANLAR'da olmayan): `settingsPairedHint` ("Bağlantı henüz denenmedi."; eşleşmiş ama denenmemiş kart), `settingsMenu` ("Seçenekler"; menü düğmesinin etiketi), `settingsTriedAgo` ("{ago} denendi"; "<ne zaman denendi>" kalıbı), `pendingWithTime` ("{sentence} {ago}", birleştirme kalıbı), birleştirme kapısı cümlesi `pendingReviewRecommends`/`pendingReviewWritten` ("İnceleyici incelemeyi yazdı ve “…” öneriyor."; D-EKRANLAR yalnız genel kalıbı veriyor), öneri sözcükleri `recommendationWordNoGo` ("no-go"), `recommendationWordUnclear` ("belirsiz"), `verdictWordMergeable` ("birleştirme"), `verdictWordNeedsFix` ("düzeltme"). Değişen değerler: `settingsStatusConnected` "Bağlı" → "Köprüye bağlı", `settingsStatusUnauthorized` "Belirteç geçersiz, yeniden eşleştir" → "Belirteç geçersiz" (alt yazı ayrı anahtar). Silinen anahtarlar: `notReady`, `settingsStatusLabel`, `settingsStatusTried`.
- Test desteği: `FakeTeamGateway.openStreams` / `maxOpenStreams` (dinlenen akış sayısı).
- Silinen test: `NotReady` golden testi (sekme artık gerçek ekran) ve K3 `P5`, `P5-eslestir` golden testleri (yerlerine `D9*`; eşleştirme sayfasının golden'ı yok, davranışı widget testlerinde). Yeniden yazılan: `home_shell_test` "hazır olmayan sekme" → "Bugün sekmesi ofisi gösterir"; K3 ayarlar testlerinin bulucuları durum kartına (`bridge-status`) ve menüye taşındı ("Eşleşmeyi kaldır" menüden), "az önce denendi" beklentileri yeni kart metinleriyle.
- Ek testler: Review Focus 3 (320 dp ve metin ölçeği 2.0: sahne, ekran ve ayarlar taşmaz, balon sahne içinde), 4 (odak değişince eski akış kapanır, açık akış en çok 1; aynı odakta yenileme yeni akış açmaz; odak kalmayınca akış kapanır), 6 (boş, ayarsız, 401, ulaşılamıyor: her biri kendi iletisi ve düğmesi, "çalışıyor" yok); 15 saniyelik yoklama ve gizliyken durma (sekme değişimi ve detay sayfası); hareketi azalt açıkken döngü yok.
- İnceleme düzeltmesi (`fix(mobile-ui): today and settings edge cases`): göreli zamanda sayı ile birim arasında bölünmez boşluk (`teamAgo*`; 320 dp'de "3 dk" bölünmüyor, `D1-320dp` yenilendi); `SettingsState.copyWith` `checkedAt`'i silebiliyor (eşleşme kaldırma, yeni eşleşme ve adres değişimi deneme anını siler); Bugün ekranı arşivlenmiş projeleri saymaz ve kart çizmez. Kırmızı: 5 test (bölünmez boşluk, D2 zaman metinleri, `checkedAt`, arşiv); yeşil: tam kapı.

### Son inceleme
- Bugün yoklaması: arka plan 15 sn yoklamasındaki tek bir geçici hata artık yüklü ofisi ve açık akışı bozmaz; hata yalnız ilk okumada ve açık yenilemede (aşağı çekme, "Yeniden dene", sekmeye dönüş) gösterilir. 401 ve ayarsız köprü her durumda terminal. Kırmızı: "tek başarısız yoklama ofisi ve akışı bozmaz" (`Expected: null Actual: Unreachable`); yeşil: üç yeni test.
- Birleştirme kapısı kuralı tek yere (`domain/team/merge_gate.dart`, `isMergeGate(gate, stage)`) taşındı; karar kartı, ayrıntı ekranı, "Senden beklenen" kartı ve D1 durum satırı onu kullanır.
- "Koşan işin son araç olayı" kuralı tek yere (`latestToolEvent`) taşındı; ofis balonu, D3 `currentActivity` ve D1 durum satırı kullanır. D1 köprü satırı `includeBridge: true` ile köprü olaylarını sayar ("Köprü çalışıyor" davranışı aynı).
- Ölü kod kaldırıldı: `TeamMember.lastActivity` ve `recommendationLine`. Silinen testler: `team_board_test` içindeki `lastActivity` beklentileri ve "kopru ve kullanici olayları karta girmez", "olay sırası karışık gelse de en büyük globalId kazanır" testleri (yalnız `lastActivity`'yi sınıyordu; aynı kural artık `latestToolEvent` testlerinde), `recommendationLine` grubu (kodda kullanılmıyordu; öneri okuma `scopeSummary` ile yapılıyor).

### Görev 7 (Step 1)
- `flutter build apk --release` geçti (64,3 MB, son inceleme düzeltmelerinden sonra yeniden derlendi).
- Telefon bağlandı. Yedek: aynı anahtarla imzalı debug APK `adb install -r`, uygulama açılmadan `founder_os.sqlite` kopyalandı (69632 bayt, SHA-1 K3 yedeğiyle aynı `1a5f35e3…`, `integrity_check` ok, `user_version` 2; 3 fikir, 2 karar, 12 olay). Sonra release `adb install -r`. Fikirler verisi yerinde (1 araştırmada, 2 karar).
- Bugün ekranı ilk açılışta eski köprüye bağlandı: "Ekip boşta", "Aktif 0/2", dört karakter `bitti` pozunda.
- Çalışan köprü Görev 1'den önceki koddu (iş yoktu); durduruldu, yeni kodla başlatıldı. `GET /api/health` → `{"status":"ok","activeProjectLimit":2}`; ortamdaki belirteçle `GET /api/projects` → 200.
- Köprü yeniden başlarken telefonda Ayarlar'da eşleştirme sayfası açıldı ve eski köprünün kodu girildi ("Kod yanlış ya da süresi dolmuş…"); bu dokunuşlar benim değil. Telefonun kendi belirteci yeni köprüde denenmedi. İlyas'la çakışmamak için koşu durduruldu.

### Görev 7 (Step 2-4)
- İlyas "sen koş" dedi. Telefonun eski belirteci yeni köprüde geçerliydi ("Bağlantıyı dene" → "Köprüye bağlı"); yeniden eşleştirme gerekmedi. Önceki eşleştirme sayfasındaki eski kod gönderilmedi.
- Proje telefondan açıldı: Bugün → "Yeni proje" → Ad "Alışveriş Listesi", Fikir "Ürün ekle, işaretle, sil; liste cihazda kalsın." → "Ekibe ver". Türkçe harfler `adb input text` ile yazılamadığı için klavyenin uzun basma menüsünden girildi.
- Zaman çizelgesi (köprü saatiyle): 23:36 açıldı → 23:37 araştırma bitti, şef başladı → 23:38 kapsam kapısı → 23:39 kapsam onaylandı (telefondan "Onayla") → 23:40 geliştirme ve doğrulama bitti → 23:41 birleştirme kapısı. Ofis her aşamada değişti: araştırmacı çalışıyor (balon "Web'de arama yapıy…") → şef çalışıyor ("README.md dosyası…") → şef "Kararını bekliyorum" → geliştirici çalışıyor → "Köprü çalışıyor" (bütün masalar `bitti`) → inceleyici "Kararını bekliyorum". Gecikme gözlenmedi; değişim en geç bir yoklama (15 sn) ya da akış olayıyla geldi.
- Kapsam kararı: şefin önerisi **no-go** idi (gerekçe ticari: pazar dolu, gelir potansiyeli düşük; belge "amaç kişisel kullanım ya da öğrenmeyse kapsam uygun; karar İlyas'ın" diyor). Plan bu koşuda kapsam kararının ekrandan verilmesini istediği için onaylandı. Bu bir deneme projesidir.
- Birleştirme kapısı: inceleyici "Birleştirilebilir", doğrulama "Geçti", bulgu satırı var (`test/pubspec_test.dart` ile ilgili). **Karar verilmedi.**
- Ham görünen (çevrilemeyen) olay metni: yok. Koşudaki bütün `tool` olayları tabloya göre çevrildi (`Glob`, `WebSearch`, `WebFetch`, `Read`, `Write`, `Grep`, `Bash: flutter create/test/analyze`, `dart format`, köprünün `flutter pub get/analyze/test: geçti` satırları). `status` olayları spec gereği köprünün metniyle görünür ("Sıraya alındı", "Koşu başladı", "Geliştirme koşusu başladı." …).
- Özet kutusu: D4 ve D5'te çıktı; çıkmayan belge olmadı.
- Ekran görüntüleri: `docs/flutter/ekranlar/d/cihaz/` (D1-calisiyor, D1-karar-bekliyor, D1-karar-bekliyor-birlestirme, D2, D3-calisiyor, D4, D5, D10). D9 (Ayarlar) köprü adresini gösterdiği için konmadı.
- Köprü bu oturumdan arka planda başlatıldı (Görev 1 öncesi kodla çalışan süreç durduruldu). Oturum kapanırsa köprü de durabilir; gerekirse kendi pencerende yeniden başlat.

### Cihazda gözlenenler (düzeltme adayı)
| Ekran | Gözlem | Not |
|---|---|---|
| D3 | Proje açıldıktan hemen sonra "Şu an" kartında etkinlik satırı yoktu ve akış "Henüz olay yok." gösterdi, oysa "Tüm adımlar (3)"; ~20 sn içinde düzeldi | ilk okumada koşan işin olayları öne çıkanlara girmiyor olabilir |
| D3 | Etkinlik uzunsa (WebSearch sorgusu) "Şu an" satırı üç noktayla kesiliyor ve " · <süre>" görünmüyor | süre ayrı tutulmalı |
| D1 | Doğrulama sırasında durum satırı "Köprü çalışıyor" / yalnız "Alışveriş Listesi"; spec "<Proje> · <etkinlik>" diyor | köprünün doğrulama satırları henüz gelmemiş olabilir |
| D1 | "Senden beklenen" cümlesi "…öneriyor. az önce" (nokta sonrası küçük harf) | göreli zaman ayrı yazılmalı ya da büyük harfle |
| D2 | Projeler açıkken kartın son durum satırı eski kaldı ("Köprü araştırma koşusu başladı.") | Projeler ekranı yoklamıyor (K3 davranışı, ertelenen bulgularda) |
| D5 | "Yazılan" ve "Bulgu" satırlarında Markdown ters tırnakları ham görünüyor (`` `lib/main.dart` ``) | özet satırından satır içi Markdown temizlenmeli |
| D1 | Geliştiricinin `bitti` pozu (elleri başında) takıldı gibi okunabiliyor | İlyas'ın görsel kararı |
| — | Kapsam kapısında bir an proje detayı kendiliğinden açık göründü; geri tuşu Bugün'e döndü. Telefonda başka dokunuş olmuş olabilir, yeniden üretilemedi | doğrulanmadı |

## Ekranlar: D çerçevelerinden farklar
| Çerçeve | Fark | Neden |
|---|---|---|
| D2 | Son etkinlik yoksa (eski köprü) son durum satırında avatarsız, tek satır fikir | `lastActivity` yokken gösterilecek metin belirtilmemiş; boş satır yerine fikir |
| D2 | Evresi bilinmeyen proje "Çalışıyor" grubunda | D-EKRANLAR bilinmeyen evreyi söylemiyor; "Aktif n" sayısına katılmaz |
| D2 | Birleştirilmiş projede son durum satırında "K" avatarı ve "Köprü ..." öneki var, görüntüde avatarsız | `lastActivity` köprüden gelince avatar ve rol adı kuralı aynı; görüntüdeki avatarsız satır belirtilmemiş |
| D2 | Çalışan kartta uzun dosya adı satırı iki satıra kırılıyor | Golden örneği daha uzun bir dosya adı kullanıyor; satır en çok 2 satır (metin ölçeği 2.0 için) |
| D2 | Bölüm başlığı 15/21 (görüntü 15/20), kart başlığı 15/21 (belge 16/22) | Yeni yazı stili yasak; mevcut `cardTitle` |
| D2 | "Yeni proje" düğmesinin zemini `bgField` | Mevcut ikincil düğme; görüntüdeki ton buna denk |
| D8 | Başlık 20/28 (görüntü 20/26) | Yeni yazı stili yasak; `titleL` |
| D8 | "Vazgeç" düğmesi yok; kapatma perde ya da geri ile | Görüntüde yok; K3'teki düğme kaldırıldı |
| D8 | Alt sayfa arkasındaki liste D8 görüntüsündeki projelerle aynı değil | Golden örneği D2 örnek verisini kullanıyor |
| D8-sınır | D8 çerçevesi yok; kural sayfası alt sayfanın üstüne biniyor (K3 ile aynı) | D-EKRANLAR "sınır K3'teki gibi" |
| D3 | "Şu an" alt satırı ve akışta şimdiki satır "Testleri çalıştırıyor" (görüntü "İlk ekranın testlerini yazıyor") | Metin `activityText` tablosundan; görevin adını köprü vermiyor |
| D3 | Akışta "Flutter projesini kurdu" yok; sonuç satırlarında ek ayrıntı ("4 rakip, 6 kaynak") yok | Öne çıkanlar `feedHighlights` kuralı (koşan işin yalnız son etkinliği); `result` cümlesi tablodaki gibi |
| D3 | "Kapsamı onayladın" avatarında "S" (görüntü "İA") | Kullanıcı baş harfi kaynağı yok (Görev 3) |
| D3 | Akış başlığının üstü ve altı biraz geniş | "Tüm adımlar" düğmesi en az 48 yüksek (§8.1) |
| D3 | Ad 20/28, fikir 13/19 | Yeni yazı stili yasak; `titleL`, `bodySmall` |
| D3-birleştirildi | Çerçeve yok; etiket + belgeler kartı (beş belge) + akış, eylem çubuğu yok | D-EKRANLAR "stopped ve merged" maddesi |
| D3-durduruldu | Çerçeve yok; aşama çubuğunda geçerli parça ret renginde, belgeler + akış | D-EKRANLAR aşama çubuğu tablosu ve "stopped ve merged" maddesi |
| D4 | Belgeler kartında sıra yeni → eski (Kapsam belgesi üstte; görüntüde Araştırma üstte) | D4 ve D5 görüntüleri sırada çelişiyor; D5 ve akışla aynı sıra seçildi |
| D4 | Belge satırının alt yazısı "Şef · 15:02" (görüntü "3 özellik · KVKK notu var") | D-EKRANLAR "alt yazı yazarın rolü ve saati" |
| D4 | "Kapsam belgesinin tamamını oku" satırının altında boşluk büyük | Satır en az 48 yüksek |
| D4-özetsiz | Çerçeve yok; özet kutusu ve öneri etiketi yok, "tamamını oku" ve düğmeler var | Review Focus 1: başlık bulunamazsa parça gösterilmez |
| D5 | Doğrulama etiketi "Geçti" (görüntü "6 test geçti") | D-EKRANLAR metni "Geçti"; test sayısı köprüden gelmiyor |
| D5 | Belgeler kartında beş satır (Kapsam ve Araştırma da var), kart eylem çubuğunun altına uzuyor, kaydırılır | D-EKRANLAR "sonucu olan her aşama için bir satır" |
| D6 | Akış satırı "Testler başarısız" (görüntü "Testler başarısız: 2 test kaldı") | Doğrulama satırı tablo metniyle |
| D6 | "Testler başarısız" satırında ok yok | Belgesi olan satırlar `result`, `message`, `error`; köprünün doğrulama satırının belgesi yok |
| D7 | Belgedeki `# Kapsam` başlığı ve "Öneri: go" satırı da görünüyor; madde aralığı biraz geniş | Belge olduğu gibi çizilir; Markdown blok aralığı tema `inner` (12) |
| D7 | Paragraf 13/19, başlık 15/21 | Yeni yazı stili yasak; `bodySmall`, `cardTitle` |
| D10 | Sağ üstte üç nokta menüsü yok | D-EKRANLAR menü tanımlamıyor; içeriği belirsiz düğme eklenmedi |
| D10 | Satırlar görüntüdekinden yüksek (her satır en az 48) | Kartta aralıklar eşit olsun diye bütün satırlar dokunulabilir satır yüksekliğinde (§8.1) |
| D10 | Adım sayıları 5/3/3 (görüntü 9/6/12) | Golden örneği kendi olaylarını kullanıyor |
| D1 | Balon "Testleri çalıştırıyor" ve durum satırı "Not Defteri · testleri çalıştırıyor" (görüntü "Testleri yazıyor…", "ilk ekranın testlerini yazıyor") | Metin `activityText` tablosundan; görevin adı köprüden gelmiyor |
| D1 | Balon geliştiricinin başının tam üstünde ortalı (görüntüde başın solunda) | D-EKRANLAR "başının üstünde ortalı"; baş noktası çizimden ölçüldü (görselin 0,37 / 0,29'u) |
| D1 | Durum satırı başlığı 15/21, alt yazı 13/19, kart başlığı 15/21 (belge 15/20, 13/18, 16/22) | Yeni yazı stili yasak; `cardTitle`, `bodySmall` |
| D1 | "Aktif projeler" kartının üstünde başlık yok, karar kartından 12 aralıkla gelir | Görüntüde başlık yok |
| D1-karar-bekliyor | Çerçeve yok; şef bekliyor pozunda, balon "Kararını bekliyorum", geliştirici "bitti" pozunda | D-EKRANLAR poz tablosu |
| D1-takıldı | Çerçeve yok; "Ekip takıldı" ve hatanın ilk satırı, takılan aşama köprünün (doğrulama) olduğu için karakterlerin hiçbiri takıldı pozunda değil | Poz rolün aşamasındaki son işe göre; doğrulama köprünün işi |
| D1-boşta | Çerçeve yok; kartın altında birincil "Yeni proje" | İpucu "Yeni bir proje ver" diyor; boş ekran çıkmaz sokak olmasın diye D2'deki düğme |
| D1-köprü-yok | Çerçeve yok; ofis kartı yerine D2'deki ileti ve "Ayarlara git", "Aktif" etiketi yok | D-EKRANLAR "ofis kartının yerinde K3'teki ilgili ileti ve düğme" |
| D1-320dp | Çerçeve yok; sahne 280 genişlikte aynı kesirlerle küçülür, karar cümlesi iki satıra kırılır | Review Focus 3 |
| D9 | Başlığın sağında üç nokta menüsü var, durum kartı biraz aşağıda | "Eşleşmeyi kaldır" menüde (D-EKRANLAR); düğme en az 48 |
| D9 | Adres alanındaki metin harf aralığı geniş görünüyor | Tema alan stili (mevcut `InputDecoration`) |
| D9-ulaşılamadı, D9-eşleşmemiş | Çerçeve yok; kart `statusNoGoBg` / `statusHoldBg` zeminde D-EKRANLAR metinleriyle | D-EKRANLAR D9 durum listesi |

## Plandan sapmalar
- Görev 3: `ActivityKind`'a plan listesinde olmayan `packagesVerified` ("Paketler indirildi") eklendi; köprünün paket satırı ajanın `flutter pub` komutundan (`packagesFetched`) ayrı bir metin istiyor.
- Görev 3: kullanıcı baş harfleri için Fikirler ekranında paylaşılacak kaynak olmadığından `AgentAvatar` varsayılan "S" kullanır (Fikirler koduna dokunulmadı).
- Görev 3, 4, 5, 6: D-EKRANLAR'da olmayan yeni l10n anahtarları eklendi; ayrıntı ilgili görev notlarındaki "Yeni metin" listelerinde (`activityTruncated`, `activityWithRole`, `teamDotPair`, `teamDurationMinutes/Hours`, `documentToday`, öneri ve hüküm etiketleri, `settingsPairedHint`, `settingsMenu`, `settingsTriedAgo`, `pendingWithTime`, birleştirme kapısı cümleleri, öneri sözcükleri). `feedNewEvents` değeri yeni → eski sıra yüzünden "Yeni olaylar ↑" oldu.
- Görev 4: D2'de başlıktaki artı düğmesi kalktı, listenin sonunda ikincil "Yeni proje" (boş listede birincil); D8'den "Vazgeç" düğmesi kalktı (görüntüde yok).
- Görev 5: belgeler kartı yeni → eski sıralandı (D4 görüntüsü eski → yeni, D5 yeni → eski gösteriyor; mimara soru olarak açık).
- Görev 5: D10 sağ üstteki üç nokta menüsü eklenmedi (içeriği tanımsız).
- Görev 5: D5'te son doğrulama kaldıysa mevcut "Testler başarısız" metni `noGo` tonunda kullanıldı (D-EKRANLAR yalnız geçti/koşulmadı diyor).
- Görev 6: boştaki D1'de (odak yok) ofis kartının altına birincil "Yeni proje" düğmesi eklendi; eşleşmiş ama denenmemiş D9 durumu için araştırma tonunda ek kart hâli ("Eşleştirildi" / "Bağlantı henüz denenmedi.") kuruldu.
- Görev 2, 3, 4, 6: D çerçevelerindeki ölçü ve stiller yerine mevcut token'lar kullanıldı (ör. `cardTitle` 15/21, `titleL` 20/28, `bodySmall` 13/19); yeni renk ya da yazı stili eklenmedi.
- Son inceleme: ölü kod (`TeamMember.lastActivity`, `recommendationLine`) kaldırıldı.

## Sorunlar
Yok.

## Ertelenen bulgular
- Görev 5: D3 "Şu an" kartındaki süre yalnız ekran yeniden çizildiğinde (yeni olay, yeniden okuma) güncellenir; olay gelmeyen uzun bir komutta "4 dk" bir süre öyle kalır. Dakikalık bir zamanlayıcı ile yenilenebilir.
- Görev 1: düşen `develop` dalında `.gitignore` ile yok sayılan dosyalar (ör. `build/`) retry `main`'e geçince izlenmeyen dosya olarak kalır; yeni geliştirme dalı bunları devralır ve `CommitAllAsync` eski çıktıyı commit'leyebilir. Çözüm: retry öncesi `git clean -fdX` ya da belirli temizlik.
- Bugün ile proje detayı arasındaki geçişte (~300 ms) rota geçişi sürerken iki SSE akışı kısa süre açık kalır.
- Detayda onay ya da yeniden denemeden sonra Projeler listesi yenilenmez (K3 davranışı).

## İlyas'tan beklenen
- **"Alışveriş Listesi" birleştirme kararı senin**: Bugün → "Kararı ver" → "Birleştir" ya da "Reddet". Şefin kapsam önerisi no-go idi (ticari gerekçe); deneme için onaylandı.
- Telefonda yeni görünümü denemek; ofis ve ekranların beğenilip beğenilmediği.
- Geliştiricinin "bekliyor" pozundaki endişeli yüz için yeniden çizim istenip istenmediği.

## Mimara sorular
- D9'da eşleşmiş ama bağlantısı henüz denenmemiş durum için kart tanımlı değil (dört durum var). Görev 6'da araştırma tonunda "Eşleştirildi" / "Bağlantı henüz denenmedi." gösteriliyor; ekran açılınca bağlantı kendiliğinden denensin mi (K3'te yalnız dokunuşla)?
- D1 birleştirme kapısı cümlesi: "İnceleyici incelemeyi yazdı ve “birleştirme” öneriyor." (hüküm "düzeltme gerekli" ise “düzeltme”). Bu metin uygun mu?
- Belgeler kartının sırası: D4 görüntüsü eski → yeni (Araştırma üstte), D5 görüntüsü yeni → eski. Görev 5'te yeni → eski seçildi; hangisi doğru?
- D5'te son doğrulama kaldıysa (`verify` failed) doğrulama etiketi ne olmalı? D-EKRANLAR yalnız "Geçti" / "Koşulmadı" diyor; şimdilik mevcut "Testler başarısız" metni `noGo` tonunda.
- D10 görüntüsünde sağ üstte üç nokta menüsü var ama içeriği tanımlı değil; eklenmedi. Proje menüsünün aynısı mı olmalı?
