# K4 yeniden tasarım ve ofis — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 4 (Projeler ve yeni proje, D2 ve D8); commit'i `feat(mobile-ui): redesigned projects list and new project sheet`.
- Sıradaki görev: Görev 5.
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

## Plandan sapmalar
Yok.

## Sorunlar
Yok.

## Ertelenen bulgular
- Görev 1: düşen `develop` dalında `.gitignore` ile yok sayılan dosyalar (ör. `build/`) retry `main`'e geçince izlenmeyen dosya olarak kalır; yeni geliştirme dalı bunları devralır ve `CommitAllAsync` eski çıktıyı commit'leyebilir. Çözüm: retry öncesi `git clean -fdX` ya da belirli temizlik.

## İlyas'tan beklenen
- Telefonda yeni görünümü denemek; ofis ve ekranların beğenilip beğenilmediği.
- Geliştiricinin "bekliyor" pozundaki endişeli yüz için yeniden çizim istenip istenmediği.

## Mimara sorular
Yok.
