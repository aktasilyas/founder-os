# SPRINT-1 / S4 raporu: Bugün ekranı K5 düzeltmeleri ve bakım

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s4-bugun-ve-bakim.md` · Issue #38 · Dal `is/38-s4-bugun-ve-bakim`

## Durum
Bitti — İlyas'ın kabulünü bekliyor.

## Kaldığı yer
- Son biten görev: Görev 7 (teslim). Plan tamam; PR #41 taslak.
- Sıradaki görev: yok (mimar incelemesi).
- Yarım iş: yok.

## Görevler
- **Görev 1 (plan kapısı):** `pendingSentence` plan kapısını önce denetler (`isPlanGate`, sonra `isMergeGate`); plan kapısında cümle "Mimar · Planı yazdı" (`teamDotPair` + `activityPlanFinished`), kapsam özetinden öneri aranmaz. Durum satırında başlık "Mimar kararını bekliyor", alt yazı "<ad> · Plan kararı". Ofis dört masalı kaldı. Yeni testler: `today_screen_test.dart` "plan kapısı: …" (ekran) ve "plan kapısı cümlesi: …" (yalnız özetle, kapı adı yokken, kapsam ve birleştirme cümleleri eskisi gibi). Denetimler: biçim, analiz (0 bulgu), `flutter test` 1043/1043 yeşil.
- **Görev 2 (A38 madde 3–4):** Kartta göreli zaman cümleden ayrı satır (`chip` 11/14, `textMuted`, ağırlık 400); cümle yeni `pendingTime` yardımcısından ayrı kuruluyor, `pendingWithTime` artık kullanılmıyor (anahtar `app_tr.arb`'de kaldı). Durum satırında etkinlik yokken (köprü ya da ajan) alt yazı "<ad> · <aşama adı>" (`stageName`, koşan işin aşaması). Sözleşmesi değişen mevcut testler güncellendi: "karar bekleniyor: …" ve "öneri okunamazsa …" artık cümle ile zamanı ayrı arıyor; plan kapısı testleri tam eşleşmeye çevrildi. Yeni testler: "doğrulama olaysız koşarken alt yazıda aşamanın adı", "ajanın henüz olayı yokken alt yazıda aşamanın adı". 320 dp ve metin ölçeği 2.0 testi yeşil. Yeniden üretilen golden'lar: `D1.png`, `D1-karar-bekliyor.png`, `D1-320dp.png` (başka görüntü değişmedi). Denetimler: biçim, analiz 0 bulgu, `flutter test` 1045/1045.
- **Görev 3 (kendiliğinden birleştirme):** `TodayNotifier._onEvent`, köprünün (`kopru`) `merge` aşamasındaki `status` olayında da arka plan yenilemesi yapar; koşul `ProjectDetailNotifier._onEvent` ile aynı. Yeni testler (`today_notifier_test.dart`, grup "kendiliğinden birleştirme"): aynı aşamadaki köprü birleştirme durum olayı listeyi bir kez daha okur ve proje "birleşti" görünür; ajanın durum olayı ve doğrulama aşamasındaki köprü durum olayı okumaz. Kırmızı görüldü (`Expected: <2> Actual: <1>`). Denetimler: biçim, analiz 0 bulgu, `flutter test` 1047/1047.
- **Görev 4 (yeniden deneme):** Kaynak: pub önbelleğindeki `riverpod-3.5.0` (`pubspec.lock` sürümü). `ProviderContainer.defaultRetry` hata veren sağlayıcıyı 200 ms'den başlayıp iki katına çıkarak (en çok 6,4 sn) 10 kez yeniden dener; `TeamException` bir `Exception` olduğu için kapsamda. Bu sürede değer `AsyncLoading(error, retrying: true)` kalır, yani hata görünmez. Uygulamanın kapsayıcısında `retry` ayarı yok. Düzeltme: `projectsProvider` ve `activeProjectLimitProvider` `retry: _noRetry` (her zaman `null`) alır. Yeni test `test/presentation/team/team_providers_test.dart`: hata hemen `AsyncError` (yükleniyor değil), 2 dakikalık sahte saatte çağrı sayısı 1 kalır, `invalidate` sonrası bir çağrı daha gider. Kırmızı görüldü (`Expected: AsyncError, Actual: AsyncLoading(error: TeamException(unreachable) …)`). Testin sonunda kapsayıcı test içinde kapatılır; kapatılmazsa `invalidate` sonrası bekleyen zamanlayıcı `!timersPending` denetimine takılıyordu. Denetimler: biçim, analiz 0 bulgu, `flutter test` 1049/1049.
- **Görev 5 (golden hata görüntüleri):** İzlenen dört dosya (`test/goldens/failures/D1-320dp_{isolatedDiff,maskedDiff,masterImage,testImage}.png`) `git rm --cached` ile çıkarıldı; `mobile/.gitignore`'a `test/goldens/failures/` eklendi. `git ls-files mobile/test/goldens/failures` boş. Kod değişmedi; `flutter test` Görev 4'teki aynı kodla 1049/1049, Görev 7'de yeniden koşulur.
- **Görev 6 (köprü testleri, #8 madde 7):** Kırmızı: düzeltmeden önce aynı commit'te üç eşzamanlı `dotnet test` (trx günlüğüyle) üçünde de `JobWorkerTests.Two_clean_items_merge_on_their_own_with_real_git` düştü (825/826); `Request_title_is_the_first_40_characters_without_cutting_a_word` bu denemede geçti. Düzeltme yalnız testte: yeni `Support/ProgressWait.cs` (gözlenen durum değişmeden 20 sn, toplam 120 sn); `WaitForJobs` iş listesinin (kimlik, aşama, durum) değişimini, `WaitForGate` kapı, aşama, evre ve işlerin durumunu ilerleme sayar. Hata iletileri aynı. Yeşil: `dotnet format --verify-no-changes` temiz, `dotnet build -warnaserror` 0 uyarı, tek koşu 826/826, üç eşzamanlı koşu üçü de 826/826. `git diff --stat -- bridge/src` boş.
- **Görev 7 (teslim):** `origin/main` (`8e62249`, yalnız belge: K-027, K-028, Y-012) dala merge commit ile alındı; plan blob değişmedi (`8db788a`). Denetimler ayrı ayrı: mobilde `dart format --set-exit-if-changed lib test` temiz, `flutter analyze` 0 bulgu, `flutter test` 1049/1049; köprüde `dotnet format --verify-no-changes` temiz, `dotnet build -warnaserror` 0 uyarı 0 hata, `dotnet test` 826/826. Fark yalnız izinli dosyalarda; `lib/l10n/**`, `screens_golden_test.dart`, `test/support/*.dart` (mevcutlar) ve `bridge/src/**` değişmedi.

```
 .../Api/ProjectEndpointsTests.cs                   |  31 +++---
 .../Application/JobWorkerFeatureLoopTests.cs       |  22 ++--
 .../FounderOs.Bridge.Tests/Support/ProgressWait.cs |  46 ++++++++
 .../2026-11-28-sprint-1-s4-bugun-ve-bakim-rapor.md |  35 ++++++
 mobile/.gitignore                                  |   3 +
 mobile/lib/presentation/team/team_providers.dart   |  10 +-
 mobile/lib/presentation/today/today_notifier.dart  |  10 ++
 .../today/widgets/office_status_row.dart           |  31 ++++--
 .../today/widgets/pending_decision_card.dart       |  43 ++++++--
 mobile/test/goldens/D1-320dp.png                   | Bin 207247 -> 206943 bytes
 mobile/test/goldens/D1-karar-bekliyor.png          | Bin 250335 -> 251433 bytes
 mobile/test/goldens/D1.png                         | Bin 262956 -> 260783 bytes
 .../goldens/failures/D1-320dp_isolatedDiff.png     | Bin 7866 -> 0 bytes
 .../test/goldens/failures/D1-320dp_maskedDiff.png  | Bin 205691 -> 0 bytes
 .../test/goldens/failures/D1-320dp_masterImage.png | Bin 204562 -> 0 bytes
 .../test/goldens/failures/D1-320dp_testImage.png   | Bin 204588 -> 0 bytes
 .../presentation/team/team_providers_test.dart     |  75 +++++++++++++
 .../presentation/today/today_notifier_test.dart    |  80 ++++++++++++++
 .../test/presentation/today/today_screen_test.dart | 120 +++++++++++++++++++--
 19 files changed, 453 insertions(+), 53 deletions(-)
```

## Plandan sapmalar
- Yok.

## Sorunlar
- Görev 6 sonunda oturumun kullanım sınırına gelindi; Görev 7 mimarın "sürdür" iletisiyle (Y-012) aynı oturumda tamamlandı.
- Görev 1 sırasında oturumun modeli kurucunun talimatıyla değişti; tur durdurulup CTO'nun "sürdür" iletisiyle sürdü. İş kaybı yok.

## Ertelenen bulgular
- Yok.

## İlyas'tan beklenen
- Yok (S5 telefon kabulü ayrı paket).

## Mimara sorular
- Yok.
