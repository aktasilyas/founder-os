# DUR-T1a telefonda iş iptal teyidi ölçümü — rapor

Plan: `docs/superpowers/plans/2026-12-01-dur-t1a-durus-teyidi-olcumu.md` (blob `c997a80`). Issue #203. Dal `is/203-dur-t1a`, taban `898c329`.

## Durum

Bitti, **bulgu var** (D2 kırmızı) — İlyas'ın kabulünü bekliyor (mimar incelemesi ve örneklem mutasyon, denetçi ACCEPT'i; K-049 kritik iş). Plan gereği kırmızı vaka düzeltilmedi ve `skip` edilmedi; uygulayıcı burada durur, düzeltme DUR-T1b'nin konusudur.

## Kaldığı yer

- Görev 1 (vakalar) ve Görev 2 (teslim denetimleri) bitti; teslim commit'i PR'da ve issue'da.
- Sıradaki: yok. Yarım iş yok. Çalışma ağacı temiz.

## Sonuç

Yeni dosya: `mobile/test/presentation/team/stop_confirmation_test.dart` (6 test). `fake_team.dart` değişmedi; ürün kodu, köprü ve ortak sözleşme değişmedi.

| # | Vaka | Sonuç |
|---|---|---|
| D1a | İstek yanıt bekliyor (`actionGate`) | Yeşil: iptal metni yok, iş koşuyor, `cancelCalls = [j-develop]`, bildirim yok |
| D1b | ACK; yeniden okunan durumda iş `running` | Yeşil: `getCalls` arttı, iptal metni yok, faz `working`, listede "Takıldı" yok |
| D2 | Köprü iş `cancelled` + faz `failed`; köprünün iptal olayı geldi | **Kırmızı** (aşağıda bulgu) |
| D3 | Köprü reddediyor (`Rejected`) | Yeşil: köprünün iletisi gösterilir, iptal metni yok, durum yeniden okunur |
| D4 | `Unreachable` ve zaman aşımı (`TimeoutException`) | Yeşil: hata metni (`bridgeUnreachableHint`, `unexpectedError('cancel')`), iptal metni yok, iş ve liste değişmez |
| P1 | İş baştan `cancelled`, faz `failed` | Yeşil: `failureCancelled`, ayrıntıda ve listede "Takıldı", "Durduruldu" yok |

Hiçbir fikstür iş `cancelled` + faz `stopped` kurmaz; iptal fikstürü köprünün `ProjectPhases` kuralına uyar (`Cancelled => Failed`).

### Bulgu: D2 — köprünün iptal olayı telefonda yeniden okuma tetiklemiyor

- **Kurgu (köprüden):** `JobEndpoints.CancelAsync` koşan işte en çok `CancelWait` (10 sn) bekler ve o an okuduğu işi döndürür; iş hâlâ `Running` olabilir (D1b). İşçi koşuyu durdurunca `JobWorker.MoveAsync(Running → Cancelled, EventType.Status, "Koşu iptal edildi.")` yazar: ajan `kopru`, tür `status`, aşama değişmez.
- **Telefonda:** `ProjectDetailNotifier._onEvent` yalnız aşama değişince, `gate`/`result`/`error` olayında ya da `merge` aşamasındaki köprü `status` olayında `reload()` çağırır (`mobile/lib/presentation/team/project_detail_notifier.dart`, `_onEvent` sonu). `develop` aşamasındaki köprü `status` olayı bunların hiçbiri değildir.
- **Görülen:** olaydan sonra `getCalls` artmadı (`Expected: a value greater than <2>, Actual: <2>`, `stop_confirmation_test.dart:152`). Ekran işi koşuyor göstermeye devam eder; iptal ancak başka bir tetikle (akışın yeniden bağlanması, ekranın yeniden açılması, aşama değişikliği) görünür.
- **Kırmızının nedeni yalnız tetiktir:** geçici yoklamada `_onEvent` koşuluna `event.type == TeamEventType.status` eklendiğinde altı vaka da yeşil döndü (`+6: All tests passed`). Değişiklik hemen geri alındı; commit'te yok. Gösterim tarafı (P1) doğrudur.
- **Öneri (DUR-T1b için, karar mimarda):** köprünün iş durum geçişi olaylarında (en azından `kopru` ajanlı `status`) yeniden okuma; ya da iptal ACK'inde iş hâlâ koşuyorsa kısa yeniden okuma.

## Denetimler (`mobile/`)

- `dart format --set-exit-if-changed lib test`: 288 dosya, 0 değişiklik.
- `flutter analyze`: No issues found.
- `flutter test`: önce **2340/2340**; sonra **2346** test, **2345 geçti, 1 kırmızı** (D2). Var olan 2340 testin hepsi aynen geçer; yeni 6 testin 5'i yeşil.

## Plandan sapmalar

- D1b ile D2 ayrı testlerdir (ortak kurulum `ackedStillRunning`); D2'nin kırmızısı D1b'nin sonucunu gizlemesin diye.
- D4 tek testte iki alt vakayı koşar: `Unreachable` ve `TimeoutException` (`Unexpected('cancel')`'a düşer).
- Listede "Takıldı" iki kez görünür: grup başlığı (`projectsGroupFailed`) ile kartın faz etiketi (`teamPhaseFailed`) aynı metin. Test bunu açıkça denetler (`expectListFailed`).

## Sorunlar

- İlk koşuda P1'in liste denetimi `findsOneWidget` ile kırmızıydı; neden yukarıdaki aynı metin. Test düzeltildi (ürün hatası değil).
- Taban koşusu sürerken ikinci `flutter test` `build/native_assets/windows/sqlite3.dll` kilidine takıldı; koşular sıraya alındı.

## Ertelenen bulgular

- **Eksik davranış kaydı:** iptal edilen iş için ayrı bir "durdu teyidi" (bildirim ya da ayrı durum) bugün yok. İptal ACK'inde bildirim gösterilmez (`_handle` yalnız `done` metni verilince gösterir; `cancel` için verilmez); teyit yalnız takıldı kartındaki `failureCancelled` ve "Takıldı" etiketiyle görünür. Hangi vaka: D1b ve D2. Beklenen ürün davranışı DUR-T1b kararıdır.
- `mobile/test/presentation/team/project_detail_screen_test.dart` içindeki "durdurulmuş: … ret yoksa genel metin" testi `stoppedAt(TeamStage.develop, status: TeamJobStatus.cancelled)` ile iş `cancelled` + faz `stopped` kurar; köprü bu birleşimi üretmez. Kapsam dışı olduğu için dokunulmadı.

## İlyas'tan beklenen

Mimar incelemesi ve denetçi ACCEPT'inden sonra kabul; D2 bulgusu için DUR-T1b kararı.

## Mimara sorular

- D2'nin kırmızı testle birleşmesi mi, yoksa DUR-T1b düzeltmesiyle birlikte mi girmesi isteniyor? (`mobile/AGENTS.md` §4.6 "kırmızı testle commit yok" ile plan kuralı "kırmızı kalır" çelişir; plan izlendi.)
