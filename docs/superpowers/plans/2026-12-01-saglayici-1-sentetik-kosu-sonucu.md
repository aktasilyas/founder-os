# SAĞLAYICI-1 — sentetik koşu sonucu matrisi

- **Sınıf** `risk:dusuk`. Yalnız köprü testleri ve teslim raporu. Yetki Y-027, kuyruk Y-029.
- **Uygulayan** Kurucunun başlattığı tek Codex Cloud görevi, `is/<no>-saglayici-1` dalı.
- **Amaç** AUTONOMY-READY gözetimli sentetik prova öncesinde, sağlayıcı çıktısı eksik ya da koşu başarısız olduğunda köprünün işi başarıya ilerletmediğini ve kullanım bilgisini nasıl kaydettiğini regresyon testleriyle sabitle.
- **Bağımlılık** Mevcut `IAgentRunner`, `FakeAgentRunner`, `StreamJsonParser` ve `JobWorker`. YEDEK-2 Windows koşusu, F0-3/5/6 ve F0-2b canlı adımıyla bağımsızdır.

## Yazma kapsamı

- `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerTests.cs`
- `bridge/tests/FounderOs.Bridge.Tests/Application/StreamJsonParserTests.cs`
- `docs/superpowers/reports/2026-12-01-saglayici-1-sentetik-kosu-sonucu-rapor.md`

Testlerde mevcut sahte koşucuyu, olay denetimlerini ve sentetik geçici depoyu kullan. `FakeAgentRunner` ve ortak fikstürler salt okunur. Üretim kodu, şema, API, roller, CI, süreç yalıtımı ve bütçe kuralları kapsam dışı. Sağlayıcı, canlı köprü, cihaz, gerçek veri ve ağ çağrısı kullanılmaz.

## Kabul matrisi

| Sentetik vaka | Beklenen mevcut davranış |
|---|---|
| Zaman aşımı | Mevcut zaman aşımı testine başarı biçimli son satırdan sonra gelen `TimeoutException` vakasını ekle. İş `Failed`, sonuç boş, kapı ve sonraki aşama yok. |
| İptal | Bekletilmiş sahte koşuyla mevcut iptal testini genişlet. İş `Cancelled`, sonuç boş, kapı ve sonraki aşama yok. Tamamlanmayı mevcut eşzamanlama yardımcısıyla bekle. |
| Kota bildirimi | Sahte `is_error: true` sonuç satırı ve çıkış 0 ile işi `Failed` tut. Sonuç, kapı ve sonraki aşama yok, sahte koşucu bir kez çağrılır. Kota metni test verisidir. Özel kota sınıflandırması, yeniden deneme veya sağlayıcı geçişi, üretim davranışı kapsamına girmez. |
| Geçersiz veya eksik son satır | Bozuk JSON son satırı ayrıştırıcıda atlanır. Geçerli sonuç satırı olmadan çıkış 0 olsa da iş `Failed`, sonuç boş, kapı ve sonraki aşama yok. |
| Kısmi kullanım | Tek sonuç satırında geçerli ölçümler korunur. Eksik, yanlış türde veya `Int64` dışındaki sayaçlar için mevcut sıfır varsayılanı doğrulanır. Bu, maliyet ya da kota ölçümü sayılmaz. |

Başarılı sonuç ve tam kullanım fikstürlerini koru. Mevcut testleri silme, atlama veya gevşetme. Tabandaki davranışı raporla. Beklentiyle kod çelişirse bulguyu rapora geçir ve üretim değişikliği için ayrı kapsam bekle.

## Denetimler ve teslim

`bridge/` içinde `dotnet restore --locked-mode`, `dotnet build -warnaserror --no-restore`, `dotnet format --verify-no-changes --no-restore` ve `dotnet test FounderOs.Bridge.sln --no-build --no-restore`. Odaklı matris ve tam koşu sonuçlarını test edilen SHA ile raporla. Platform, geçen, başarısız ve atlanan sayıları ayrı kaydedilir. Bağımsız inceleme ve aynı uçta test için taslak uygulama PR'ı aç. Bir düzeltme turu Y-027 şart 7 ile sınırlı.

Bu paket sentetik regresyon kanıtı üretir. P0 kapanışı ve AUTONOMY-READY kabulü ayrı kanıtlara bağlıdır.
