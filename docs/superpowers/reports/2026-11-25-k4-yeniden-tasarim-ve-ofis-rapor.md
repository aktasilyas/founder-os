# K4 yeniden tasarım ve ofis — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 3 (varlıklar ve ortak parçalar); commit'i `feat(mobile-ui): office assets, agent avatar, stage segments, activity sentences`.
- Sıradaki görev: Görev 4.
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

## Ekranlar: D çerçevelerinden farklar
| Çerçeve | Fark | Neden |
|---|---|---|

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
