# K4 yeniden tasarım ve ofis — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 5 (Proje detayı, belge ve tüm adımlar, D3-D7 ve D10); commit'i `feat(mobile-ui): redesigned project detail, decisions, documents and all steps`.
- Sıradaki görev: Görev 6.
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

## Plandan sapmalar
Yok.

## Sorunlar
Yok.

## Ertelenen bulgular
- Görev 5: D3 "Şu an" kartındaki süre yalnız ekran yeniden çizildiğinde (yeni olay, yeniden okuma) güncellenir; olay gelmeyen uzun bir komutta "4 dk" bir süre öyle kalır. Dakikalık bir zamanlayıcı ile yenilenebilir.
- Görev 1: düşen `develop` dalında `.gitignore` ile yok sayılan dosyalar (ör. `build/`) retry `main`'e geçince izlenmeyen dosya olarak kalır; yeni geliştirme dalı bunları devralır ve `CommitAllAsync` eski çıktıyı commit'leyebilir. Çözüm: retry öncesi `git clean -fdX` ya da belirli temizlik.

## İlyas'tan beklenen
- Telefonda yeni görünümü denemek; ofis ve ekranların beğenilip beğenilmediği.
- Geliştiricinin "bekliyor" pozundaki endişeli yüz için yeniden çizim istenip istenmediği.

## Mimara sorular
- Belgeler kartının sırası: D4 görüntüsü eski → yeni (Araştırma üstte), D5 görüntüsü yeni → eski. Görev 5'te yeni → eski seçildi; hangisi doğru?
- D5'te son doğrulama kaldıysa (`verify` failed) doğrulama etiketi ne olmalı? D-EKRANLAR yalnız "Geçti" / "Koşulmadı" diyor; şimdilik mevcut "Testler başarısız" metni `noGo` tonunda.
- D10 görüntüsünde sağ üstte üç nokta menüsü var ama içeriği tanımlı değil; eklenmedi. Proje menüsünün aynısı mı olmalı?
