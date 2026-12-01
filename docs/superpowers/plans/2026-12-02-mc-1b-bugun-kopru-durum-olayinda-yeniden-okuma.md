# MC-1b: Bugün ekranı köprünün iş durum olayında yeniden okur

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: duruş görünürlüğü). Ürün kodu değişir. Plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-mc-1b`, `origin/main`'den |
| Rapor | `docs/superpowers/reports/2026-12-02-mc-1b-bugun-kopru-durum-olayinda-yeniden-okuma-rapor.md` |
| Kaynak | MC-1a bulgusu G3 (ilk yarı): issue #202, PR #229 (`5cd423c`), rapor "Ölçüm tablosu" |
| Program | AUTONOMY-READY spec §4 "Görünürlük"; program §3 |

## Beş satır

- **Sonuç:** Köprü odak projedeki bir işin durumunu değiştirdiğinde (iptal dahil) Bugün ekranı 15 saniyelik yoklamayı beklemeden yeniden okur. İptal edilen koşu olaydan hemen sonra "çalışıyor" görünmez.
- **Kural:** En küçük düzeltme: proje ayrıntısındaki koşulun (DUR-T1b, PR #218) aynısı. İyimser gösterim yok; durum yalnız yeniden okunan veriden gelir. Yeni metin, yeni gösterge yok.
- **Neden:** MC-1a ölçtü: iptalden sonra Bugün ekranı en çok 15 sn "Geliştirici çalışıyor" diyor; aynı olay proje ayrıntısında hemen okutuyor. İki ekran aynı olayda farklı davranıyor.
- **En küçük kanıt:** MC-1a'nın G3 testinin ilk yarısı beklentisi çevrilerek yeşil; notifier testine üç vaka; tam paket yeşil.
- **Kapsam dışı (ayrı dilim, önce tasarım kararı):** iptalin düşen koşudan ayırt edilmesi, `stopped` ve `merged` için durum metni (G1), son olay zamanı (G2), bayatlık göstergesi (G4), kullanım (G5). Köprü, ortak sözleşme, cihaz.

Yeni yetenek yazılmadığı için "Hazır seçenekler" bölümü yoktur (K-028: var olan koşulun ikinci ekrana taşınması).

## Üretici kaynakları (`main@ccf9926`)

| Olgu | Kaynak |
|---|---|
| Köprünün `status` olayı yalnız iş durum geçişinde yazılır (kuyruk→koşu, koşu→bitti, koşu→iptal); ajan `kopru` | `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`, `MoveAsync` |
| Bugün'ün bugünkü yeniden okuma koşulu: aşama değişimi; `gate`, `result`, `error`; ya da `merge` aşamasındaki köprü `status` olayı | `mobile/lib/presentation/today/today_notifier.dart`, `_onEvent` |
| Proje ayrıntısındaki koşul: köprü ajanının her `status` olayı | `mobile/lib/presentation/team/project_detail_notifier.dart`, `_onEvent` (`jobMoved`) |
| Yineleme süzgeci: aynı `globalId` ikinci kez işlenmez | `today_notifier.dart`, `_onEvent` başı |
| Bugünkü davranışı sınayan testler | `mobile/test/presentation/today/today_notifier_test.dart` ("aynı aşamadaki köprü birleştirme durum olayı yeniden okur"; "ajanın durum olayı ve başka aşamadaki köprü durum olayı okumaz"); `mission_control_visibility_test.dart` G3 |

## Değişiklik

`TodayNotifier._onEvent` içindeki "köprünün `merge` aşamasındaki durum olayı" koşulu genişler: **köprü ajanının her `status` olayı** arka plan yeniden okuması başlatır (aşamadan bağımsız). Başka ajanların `status` olayları bugünkü gibi okutmaz. Başka ürün dosyası değişmez.

Yük: köprü bu olayı iş başına birkaç kez yazar; yeniden okuma arka plandadır ve geçici hatada yüklü ekranı korur (MC-1a G4).

## Vakalar

| # | Vaka | Beklenen |
|---|---|---|
| F1 | Odak projede aynı aşamada (`develop`) köprünün `status` olayı | Yoklama süresi dolmadan bir kez yeniden okunur (`listCalls` ve `getCalls` artar) |
| F2 | Aynı aşamada başka ajanın (`sef`, bilinmeyen ad) `status` olayı | Yeniden okunmaz |
| F3 | Aynı `globalId` ile köprü `status` olayı iki kez gelir | Bir kez yeniden okunur |
| F4 | Odak olmayan projenin akış olayı (abonelik değişmişken gelen eski olay) | Yeniden okunmaz (var olan koruma) |
| G3 | MC-1a testi, ilk yarı: iptal olayından sonra 1 sn içinde | Sayaçlar artar, başlık `officeStuck`; test adındaki "(bulgu)" yalnız ikinci yarı için kalır |
| G3 ikinci yarı | İptal düşen koşudan ayırt edilmez | Değişmeden kalır ("(bulgu)"); iptal metni denetimi harf duyarsız yazılır |
| G1, G2, G4, G5, P1 | MC-1a testleri | Değişmeden yeşil |

Var olan "ajanın durum olayı ve başka aşamadaki köprü durum olayı okumaz" testinin köprü yarısı artık eski davranışı sınar: yalnız o yarının beklentisi çevrilir (köprü olayı okutur), ajan yarısı aynen kalır. Başka var olan testin beklentisi değişmez; değişmesi gerekirse uygulayıcı durur.

## Yazma kapsamı

- `mobile/lib/presentation/today/today_notifier.dart` (yalnız `_onEvent` koşulu ve yorumu).
- `mobile/test/presentation/today/today_notifier_test.dart` (F1–F4 eklemesi; yukarıdaki tek testin köprü yarısı).
- `mobile/test/presentation/today/mission_control_visibility_test.dart` (yalnız G3 testi).
- Rapor dosyası.
- **Dokunulmaz:** öteki `mobile/lib/**`, `mobile/lib/l10n/**`, `bridge/**`, şema, `pubspec.yaml`, öteki testler.

## Görevler

1. F1–F4'ü yaz ve G3'ün ilk yarısını çevir; F1 ve G3 kırmızı görülür (önce test).
2. `_onEvent` koşulunu değiştir; hepsi yeşil.
3. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`. Test sayısı önce ve sonra yazılır (taban, işin ayrıldığı `main` ucundaki sayıdır).

## Kabul

- Vakaların hepsi geçiyor; ürün kodu farkı yalnız `_onEvent`; farkta yalnız izinli dosyalar; tam paket yeşil.
- Mimar kendi kopyasında koşar ve mutasyon yapar: (a) koşul geri alınınca F1 ve G3 kırmızı; (b) koşul bütün ajanlara açılınca F2 kırmızı; (c) yineleme süzgeci kalkınca F3 kırmızı.
- İşletim kanıtı satırları mimar ACCEPT yorumunda. Mock ile gerçek sınırı: sahte köprü ve masaüstü test koşusu; gerçek köprüde ve cihazda iptalin Bugün ekranında görünme süresi gerçek entegrasyon kapısıdır.
- Denetçi aynı SHA için ACCEPT veriyor.
