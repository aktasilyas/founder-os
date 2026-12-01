# ALPHA-A3b rapor: alt sayfalarda geç kapanma koruması

Plan: `docs/superpowers/plans/2026-11-30-alpha-a3b-gec-kapanma.md` (blob `36e8533`). Issue #173. Dal `is/173-alpha-a3b`, taban `origin/main` `a88aa5f`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi, Codex CTO karşı kontrolü ve `risk:orta` için denetçi ACCEPT'i).

## Kaldığı yer

- Görev 1, 2, 3 bitti; tek commit (aşağıda "Plandan sapmalar"). Sıradaki görev yok.
- Yarım iş yok.

## Yapılan

**Görev 1: testler (önce kırmızı görüldü).** Yeni dosyalar:
- `mobile/test/support/late_close_harness.dart`: küçük GoRouter uygulaması (kök, üstüne açılan "alttaki" ekran, `/fikirler`, `/fikir/:id`); `closeMidAnimation` (pop, 50 ms pump, sayfa hâlâ `mounted` ve rotası güncel değil diye doğrulanır), `closeFully` (pop, `pumpAndSettle`, sayfa söküldü), `expectBelowIntact` (istisna yok, alt sayfa yok, alttaki ekran yerinde ve en üstte).
- `mobile/test/presentation/ideas/capture_sheet_late_close_test.dart` (7 test): başarı, bulunamadı, beklenmeyen hata × (animasyon ortası, tam söküm); Vazgeç kayıt beklerken pasif.
- `mobile/test/presentation/brief/import_sheet_late_close_test.dart` (7 test): başarı × (animasyon ortası, tam söküm) bildirim görünür ve fikre yönlendirme yok; şema hatası ve beklenmeyen hata × (animasyon ortası, tam söküm); Kapat aktarma beklerken pasif.
- `mobile/test/presentation/settings/pair_sheet_late_close_test.dart` (4 test): `paired` ve `wrongCode` × (animasyon ortası, tam söküm). Yalnız sahte `SettingsController` (depo, köprü, cihaz yok; denetçi notu 3).

Düzeltmeden önce kırmızı olan 7 test (18'in):
- capture: başarı (animasyon ortası), bulunamadı (animasyon ortası), Vazgeç pasif — `Found 0 widgets with key [<'late-close-below'>]` ve `Expected: null, Actual: <Closure>`.
- import: başarı (animasyon ortası) alttaki ekran kapandı; başarı (tam söküm) `Found 0 widgets with text "Dosya içe aktarıldı"`; Kapat pasif `Expected: null`.
- pair: `paired` (animasyon ortası) alttaki ekran kapandı.

Öteki 11 test düzeltmeden önce de yeşildi (hata kolları yalnız `setState` yapıyordu, istisna doğurmuyordu; tam sökümde `mounted` zaten yanlış). Kural gereği korunsunlar diye duruyorlar.

**Görev 2: düzeltme (Sözleşme 1–4).** A3 R1'deki `_routeIsCurrent` kalıbı aynen:
- `capture_sheet.dart`: başarı ve `NotFoundIssue` kolunda gezinme yalnız `mounted && _routeIsCurrent`; `finally` içindeki `setState` de; Vazgeç `_busy` iken pasif.
- `import_sheet.dart`: `ImportDone` kolu önce ele alınır. Sayfa güncelse pop ve `openImportedIdea`; güncel değilse yönlendirme yok. Bildirim her durumda `await`'ten önce yakalanan `messenger` ile ve yalnız `messenger.mounted` iken gösterilir; sayfa kapanmışken `context` ya da `ref` okunmaz (denetçi notu 1). `ImportFailed`, vazgeçme, hata kolları ve `finally` yalnız sayfa güncelken `setState` yapar. Kapat `_busy` iken pasif.
- `pair_sheet.dart`: `await` sonrası `!mounted || !_routeIsCurrent` ise dönülür (pop da `setState` de yok). Sayfada `_busy`'ye bağlı kapat düğmesi yok; Sözleşme 4 uygulanmaz.

**Görev 3: teslim** (`mobile` klasöründe):
- `dart format --set-exit-if-changed lib test`: 272 dosya, 0 değişti.
- `flutter analyze`: No issues found.
- `flutter test`: önce 1741, sonra 1759 (+18 yeni), hepsi geçti. Mevcut testler değişmedi.
- `flutter build apk --debug`: derlendi.

Goldens değişmedi. `app_tr.arb`, `pubspec.yaml`, öteki `lib` dosyaları değişmedi. Cihaz ve köprü çalıştırılmadı.

## Plandan sapmalar

- Görev 1 ve 2 tek commit: `mobile/AGENTS.md` §4.6 "kırmızı testle commit yok" kuralı yüzünden testler düzeltmeyle birlikte commit edildi; kırmızı çıktı yukarıda kayıtlı. Mimar düzeltmeyi geçici geri alarak aynı kırmızıyı kendi kopyasında görebilir.
- "Önce" test sayısı ayrı bir koşuyla değil, sonradan çıkarımla: mevcut test dosyaları değişmedi, yeni dosyalar 18 test ekliyor (1759 − 18 = 1741).
- Testler yeni `test/support/late_close_harness.dart` yardımcısını kullanır (`mobile/test/**` kapsamında); uygulama kodunda ortak yardımcı yok (plan "Kapsam dışı").

## Sorunlar

Yok.

## Ertelenen bulgular

- `capture_sheet.dart`'ta `ValidationError` ve öteki `ActionIssue` kolları alanı `setState` dışında atar ve `finally`'deki `setState`'e güvenir; sayfa güncel değilken atama görünmez ama zararsız. Davranış değişikliği olmadığı için dokunulmadı.

## İlyas'tan beklenen

Yok (kabul mimar, Codex CTO ve denetçi üzerinden).

## Mimara sorular

Yok.
