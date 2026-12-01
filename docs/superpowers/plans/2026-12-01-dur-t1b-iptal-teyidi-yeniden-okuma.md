# DUR-T1b: Köprünün iş durum olayında telefonun yeniden okuması

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: duruş ve kurucu kontrolü). Ürün kodu değişir. Plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/215-dur-t1b`, **`is/203-dur-t1a` ucundan (`6b9f814`) açılır** |
| Rapor | `docs/superpowers/reports/2026-12-01-dur-t1b-iptal-teyidi-yeniden-okuma-rapor.md` |
| Kaynak | DUR-T1a bulgusu: issue #203, PR #213 (`6b9f814`), rapor "Bulgu: D2" |
| Bağımlılık | PR #213 için mimar ve denetçi kabulü (ölçüm doğru). Ortak sözleşme ve köprü değişmez |

## Beş satır

- **Sonuç:** Köprü bir işin durumunu değiştirdiğinde (iptal dahil) telefon projeyi yeniden okur; iptal, kullanıcı ekranı elle yenilemeden görünür. DUR-T1a'nın kırmızı D2 testi yeşile döner.
- **Kural:** En küçük düzeltme. İyimser gösterim eklenmez: teyit yine yalnız yeniden okunan durumdan gelir. D1a, D1b, D3, D4 ve P1 değişmeden yeşil kalır.
- **Neden:** Bugün iptal isteği kabul edildiği anda iş hâlâ koşuyorsa telefon "koşuyor" göstermeye devam eder; kurucu durdurduğu işin durduğunu göremez.
- **En küçük kanıt:** `stop_confirmation_test.dart` 6/6; notifier testine iki yeni vaka; tam paket yeşil.
- **Kapsam dışı:** köprü, ortak sözleşme, yeni bildirim ya da yeni durum metni (ayrı ürün kararı), proje/global durdurma ve süreç ağacı (F0-6), cihaz.

## Üretici kaynakları (`main@898c329`)

| Olgu | Kaynak |
|---|---|
| Köprünün `status` türündeki olayı yalnız iş durum geçişinde yazılır | `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`: `EventType.Status` yalnız `MoveAsync` çağrılarında (kuyruk→koşu, koşu→bitti, koşu→iptal); ajan `BridgeAgent = "kopru"` |
| İptal olayı | `MoveAsync(Running → Cancelled, EventType.Status, "Koşu iptal edildi.")`; aşama değişmez |
| İptal isteği koşan işte en çok 10 sn bekler, iş hâlâ koşuyor dönebilir | `bridge/src/FounderOs.Bridge/Api/JobEndpoints.cs`, `CancelWait` |
| Telefonun bugünkü yeniden okuma koşulu | `mobile/lib/presentation/team/project_detail_notifier.dart`, `_onEvent`: aşama değişimi; `gate`, `result`, `error`; ya da `merge` aşamasındaki köprü `status` olayı |
| Telefondaki köprü ajan adı | `mobile/lib/domain/team/activity_text.dart`, `bridgeAgent` |

## Değişiklik

`_onEvent` içindeki "köprünün `merge` aşamasındaki durum olayı" koşulu genişler: **köprü ajanının her `status` olayı** yeniden okutur (aşamadan bağımsız). Başka ajanların `status` olayları bugünkü gibi okutmaz. Başka dosyada ürün kodu değişmez.

Gerekçe: köprü `status` olayını yalnız iş durumu değiştiğinde yazar; her biri telefondaki durumu eskitir. Olay sayısı iş başına birkaç tanedir, yeniden okuma yükü sınırlıdır.

## Vakalar

| # | Vaka | Beklenen |
|---|---|---|
| D2 | DUR-T1a testi, değişmeden | Yeşil |
| D1a, D1b, D3, D4, P1 | DUR-T1a testleri, değişmeden | Yeşil; iyimser gösterim yok |
| E1 | Aynı aşamada köprünün `status` olayı (`develop`) | Bir kez yeniden okunur |
| E2 | Aynı aşamada başka ajanın (`sef`, bilinmeyen ad) `status` olayı | Yeniden okunmaz (var olan "sonrakilerde okumaz" testi değişmeden geçer) |
| E3 | Aynı `globalId` ile köprü `status` olayı iki kez gelir | Bir kez yeniden okunur (yineleme süzgeci korunur) |

Var olan "aynı aşamada köprünün durum olayı (otomatik birleştirme) okutur" testi değişmeden geçer.

## Yazma kapsamı

- `mobile/lib/presentation/team/project_detail_notifier.dart` (yalnız `_onEvent` koşulu ve yorumu).
- `mobile/test/presentation/team/project_detail_notifier_test.dart` (yalnız E1–E3 eklemesi).
- Rapor dosyası.
- **Dokunulmaz:** `stop_confirmation_test.dart` (DUR-T1a'dan aynen gelir), öteki `mobile/lib/**`, `bridge/**`, şema, `pubspec.yaml`.

## Görevler

1. E1–E3'ü yaz; E1 kırmızı, D2 kırmızı görülür (önce test).
2. `_onEvent` koşulunu değiştir; E1–E3 ve `stop_confirmation_test.dart` 6/6 yeşil.
3. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`. Sayı önce (2345 geçer, 1 kırmızı) ve sonra yazılır.

## Birleşme sırası

- PR #213 kırmızı testle tek başına birleşmez (`mobile/AGENTS.md`: kırmızı testle commit yok). Taslak kalır ve ölçüm kanıtı olarak kabul edilir.
- Bu işin PR'ı #213'ün commit'lerini içerir; birleşince #213 kapatılır ve #203 ile bu iş birlikte `durum:bitti` olur.

## Kabul

- Vakaların hepsi geçiyor; `stop_confirmation_test.dart` DUR-T1a ucundaki haliyle bayt bayt aynı (`git diff --quiet 6b9f814 HEAD -- <dosya>`).
- Ürün kodu farkı yalnız `_onEvent`; tam paket yeşil.
- Mimar kendi kopyasında koşar ve mutasyon yapar: koşul geri alınınca D2 ve E1 kırmızı; koşul bütün ajanlara açılınca E2 kırmızı.
- İşletim kanıtı satırları mimar ACCEPT yorumunda. Cihazda ve gerçek köprüde iptal akışı bu kabulün dışındadır (gerçek entegrasyon kapısı).
- Denetçi aynı SHA için ACCEPT veriyor.
