# P-A: köprü belge ayrıştırıcılarının sağlamlığı — rapor

Plan: `docs/superpowers/plans/2026-11-28-pa-ayristirici-saglamligi.md` · Issue #58 · Dal `is/58-pa-ayristirici` · Uygulayan: Claude Code (Sonnet 5.5), CTO başlattı (Y-011, Y-016).

## Durum

Bitti — İlyas'ın kabulünü bekliyor. Başlangıç 22:40, bitiş 23:06 (UTC+3). Taslak PR #60.

## Kaldığı yer

- Başlangıç: `6bb03fd` (`origin/main`). Kapılar tuttu: plan blob `de93b9d`, onaylanan commit `551301f` `main`'in atası, `bridge/src` ve `bridge/tests` tabanı değişmemiş, ağaç temiz.
- Görev 1: `bff8d1a`. Taslak PR #60.
- Görev 2: `30bd33b`.
- Görev 3: `df9a315`.
- Görev 4 (teslim): bu commit. Son biten: Görev 4. Sıradaki: mimar incelemesi; birleştirme kurucunun.

## Görevler

### Görev 1: çit kuralı `Markdown`'a

- `Markdown.Fences(IReadOnlyList<string>)`: her satır için çit içi bilgisi ve metin biterken çitin açık kalıp kalmadığı. Açılış ve kapanış satırları çit içi. Kural `TaskDocument`'teki ile aynı (karakter, uzunluk, kapanışta yalnız boşluk); satır sonundaki `\r` kapanışta `Trim` ile düşer.
- `TaskDocument.Extract` kendi çit işlevleri yerine `Markdown.Fences` kullanır; satırları yine yalnız `\n`'den böler (konumlar korunur). `TaskDocumentTests` değiştirilmeden geçti.
- `MarkdownTests`: üç ters tırnak; dört içinde üç; `~~~` (ters tırnakla kapanmaz); bilgi dizili açılış ve bilgi dizili satırın kapatmaması; kapanmamış çit; CRLF ve baştaki boşluk; iki ters tırnak çit değildir (7 test).
- Kırmızı: yardımcı yokken derleme hatası (`'Markdown' bir 'Fences' tanımı içermiyor`).
- Denetimler: format 0, `build -warnaserror` 0 uyarı 0 hata, `dotnet test` 863/863 (önce 856).

### Görev 2: plan ve inceleme ayrıştırıcıları

- `PlanDocuments.Parse`: önce `Markdown.Fences`; kapanmamış çit → "Mimar çıktısında kapanmamış kod çiti var." Bölme noktası çit dışındaki tam `# Yol haritası` satırı; hiç yoksa bugünkü ileti, birden çoksa "Mimar çıktısında birden çok `# Yol haritası` başlığı var." Mimari belge, bölme noktasından önceki çit dışı ilk tam `# Mimari` satırından başlar; yoksa bugünkü gibi bölme noktasından önceki bütün metin. Kapanmamış çit denetimi başlık aramasından önce gelir.
- `ReviewDocuments.Mergeable`: çit içindeki satırlar atlanır; kapanmamış çit sona dek sürdüğü için ondan sonraki hüküm sayılmaz. `BlockingFindings` değişmedi.
- `PlanDocumentTests`: `Preamble_before_the_plan_ends_up_in_the_architecture_document` yerine `Preamble_before_the_plan_is_dropped_from_the_architecture_document` (belge `# Mimari` ile başlar, giriş cümlesi yok). Yeni: çit içinde `# Yol haritası` ve ardından gerçek başlık; başlık yalnız çit içinde (başlık yok hatası); iki gerçek başlık; kapanmamış çit; `# Mimari` olmayan çıktı (eski davranış); çit içindeki `# Mimari` başlangıç sayılmaz. `plan-ornek.md` ve spike örneği testleri değişmeden geçti.
- `ReviewDocumentTests`: planın dört durumu. Mevcut testler değişmeden geçti.
- Kırmızı: 9 test başarısız (iki test eski davranışla zaten geçiyordu: çit dışı "düzeltme gerekli" çelişkide zaten `false`; `# Mimari` olmayan çıktı eski davranışı sabitler).
- Denetimler: format 0, `build -warnaserror` 0 uyarı 0 hata, `dotnet test` 873/873.

### Görev 3: görev tanımında `## Kabul ölçütleri` zorunlu

- `TaskDocument.Extract`: başlık satırından sonra, çit dışında tam `## Kabul ölçütleri` satırı (sondaki boşluk yok sayılır) ve altında, bir sonraki çit dışı `## ` satırına ya da metnin sonuna dek en az bir boş olmayan satır aranır; yoksa `null`. Başlıktan önceki bölüm sayılmaz. Yeni sabit `TaskDocument.AcceptanceHeading`.
- `JobWorker.SpecFormatMessage`: "Görev tanımı beklenen biçimde değil. Belgede içi dolu bir \"## Kabul ölçütleri\" bölümü bulunmalı." (tek cümle eklendi; başka satır değişmedi).
- `TaskDocumentTests` yeni: bölüm yok; bölüm yalnız çit içinde; bölüm yalnız başlıktan önce; boş bölüm (üç biçim: ardından `## `, yalnız boşluk satırları, metnin sonu); dolu bölüm kabul; belgenin sonunda dolu bölüm kabul.
- `TaskDocumentTests` mevcut örnekleri: ret nedeni değişmesin diye bölüm eklenenler: `Document_without_heading_is_rejected`, `Heading_without_a_name_is_rejected` (dört örnek), `Shorter_fence_inside_a_longer_one_does_not_close_it`; pozitif `Well_closed_fence_with_info_string_in_the_body_is_kept`. `Heading_without_a_body_is_rejected` değişmedi (gövdesi boş belgede bölüm olamaz; ret nedeni hâlâ boş gövde).
- Bu şart yüzünden kırılan öteki testler (36 test; kırmızı koşuda görüldü) ve eklenen bölüm:
  - `Application/JobWorkerFeatureLoopTests.cs`: `Team.Task` örnek görev metni (özellik döngüsü testlerinin hepsi bunu kullanır).
  - `Api/ProjectEndpointsTests.cs`: `OneTask` örnek görev metni.
  - `Application/JobWorkerTests.cs` `Spec_without_a_task_heading_outside_a_fence_fails`: çit içindeki örneğe bölüm eklendi (ret çitten gelsin).
  - `gorev-ornek.md` zaten bölüm taşıyordu; değişmedi.
- Kırmızı: yeni 6 test başarısız, sonra kod; kod sonrası 36 entegrasyon testi kırıldı, örnekler düzeltilince yeşil.
- Denetimler: format 0, `build -warnaserror` 0 uyarı 0 hata, `dotnet test` 881/881.

### Görev 4: teslim

- Test sayısı: önce 856, sonra 881 (+25: `MarkdownTests` 7, `PlanDocumentTests` +6 (bir test tersine çevrildi), `ReviewDocumentTests` 4, `TaskDocumentTests` +8 (Theory örnekleri dahil)).
- Son denetim (`df9a315` kodu): `dotnet format --verify-no-changes` 0, `dotnet build -warnaserror` 0 uyarı 0 hata, `dotnet test` 881/881.
- Fark yalnız planın Kapsam dosyalarında: `Markdown.cs`, `PlanDocument.cs`, `ReviewDocument.cs`, `TaskDocument.cs`, `JobWorker.cs` (tek satır, ileti), dört ilgili test dosyası, Görev 3 yüzünden kırılan üç test dosyası (yukarıda), rapor. Köprü çalıştırılmadı, `claude` çağrılmadı.

## Plandan sapmalar

- `JobWorkerTests.Spec_without_a_task_heading_outside_a_fence_fails` içindeki beklenen hata metni, yeni `SpecFormatMessage` ile güncellendi. Plan, kırılan testlerde yalnız örnek görev metinlerinin değişmesini söylüyor; ama bu test iletinin eski metnini harfiyen sınıyordu ve planın istediği ileti değişikliği bunu kaçınılmaz kılıyor. Beklenen davranış (iş `failed`, klasör yok) aynı.

## Sorunlar

Yok.

## Ertelenen bulgular

- `Markdown.Section` kendi, daha gevşek çit kuralını kullanıyor (satır ```` ``` ```` ya da `~~~` ile başlıyorsa aç/kapa; uzunluk ve karakter bakılmaz). Plan kapsamında değiştirilmedi (`BlockingFindings` değişmez kuralı); ileride `Fences`'e bağlanabilir.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
