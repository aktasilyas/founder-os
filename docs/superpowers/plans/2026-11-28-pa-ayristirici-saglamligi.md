# P-A: köprü belge ayrıştırıcılarının sağlamlığı

Issue #58. Sınıf: `risk:orta`. Yetki: `YETKILER.md` Y-016. Karar: K-031. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'sinde. Dal: `is/58-pa-ayristirici`. Rapor: `docs/superpowers/reports/2026-11-28-pa-ayristirici-saglamligi-rapor.md`.

## Amaç

SPRINT-1 kabul koşusunda ve S7'de görülen, F0-5'e bırakılmış dört ayrıştırıcı açığını kapatmak. Hepsi aynı kökten gelir: ajan çıktısındaki kod çiti ve giriş cümlesi belge sınırı sayılıyor. S7 bunu görev tanımı için çözdü (`TaskDocument`); bu iş aynı kuralı plan ve inceleme belgelerine taşır ve görev tanımına eksik kalan tek şartı ekler.

Hazır seçenekler bölümü yok: sınıf içi bakım işidir (K-028). Yeni paket eklenmez.

## Kapsam

Yalnız şu dosyalar değişir:

- `bridge/src/FounderOs.Bridge/Domain/Docs/Markdown.cs`
- `bridge/src/FounderOs.Bridge/Domain/Docs/PlanDocument.cs`
- `bridge/src/FounderOs.Bridge/Domain/Docs/ReviewDocument.cs`
- `bridge/src/FounderOs.Bridge/Application/TaskDocument.cs`
- `bridge/src/FounderOs.Bridge/Application/JobWorker.cs`: yalnız `SpecFormatMessage` metni (Görev 3)
- `bridge/tests/FounderOs.Bridge.Tests/**`: ilgili dört test dosyası; ayrıca yalnız Görev 3 yüzünden kırılan testlerin örnek görev metinleri (hangileri olduğu rapora yazılır)
- Rapor dosyası

Dokunulmaz: `bridge/spike/**` (#16'nın alanı), `bridge/roles/**`, `bridge/templates/**`, `mobile/**`, `src/**`, `docs/**` (rapor dışında). `JobWorker`'ın akışı, durum geçişleri ve `QualityGate` değişmez.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Her görevden sonra rapor güncellenir, commit edilir, dala push edilir (uzak uç `git ls-remote` ile doğrulanır), issue'ya tek satır yazılır. Rapora adres, kullanıcı yolu ve belirteç yazılmaz.
- Her görev `bridge/` içinde üçü yeşilken biter: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- Köprü çalıştırılmaz, `claude` çağrılmaz, gerçek koşu yoktur. Yalnız birim testleri.
- Test önce yazılır, kırmızı görülür, sonra kod.
- Kapsam dışı bir dosyanın değişmesi gerekiyorsa durulur ve rapora yazılır.
- Teslim: taslak PR, issue #58'e bağlı. En çok bir düzeltme turu; ikinci tur gerekirse mimar işi kapatır ve kurucuya yazar.
- Ölçüm (K-031): raporun "Durum" bölümüne başlangıç ve bitiş saati (UTC+3) yazılır.

## Ortak kural: kod çiti

`TaskDocument` içindeki kural aynen geçerlidir: çit, satır başında (baştaki boşluklardan sonra) en az üç aynı karakterle (`` ` `` ya da `~`) açılır; aynı karakterden, açılıştan kısa olmayan bir dizi ve ardından yalnız boşlukla kapanır; arası çit içidir.

## Görev 1: çit kuralını `Markdown`'a taşı

- [ ] `Markdown.cs`'e saf bir yardımcı ekle: satır listesini alır, her satır için "çit içinde mi" bilgisini ve metin biterken çitin açık kalıp kalmadığını verir. Açılış ve kapanış satırlarının kendisi çit içi sayılır.
- [ ] `TaskDocument` kendi özel çit işlevleri yerine bu yardımcıyı kullanır. Davranış değişmez: `TaskDocumentTests` içindeki mevcut 19 test **değiştirilmeden** geçmelidir. Geçmiyorsa `TaskDocument`'e dokunma, yardımcıyı yalnız Görev 2'de kullan ve nedenini rapora yaz.
- [ ] `MarkdownTests`: üç ters tırnak; dört ters tırnak içinde üç ters tırnak; `~~~`; bilgi dizili açılış (`` ```dart ``); kapanmayan çit; CRLF.

## Görev 2: plan ve inceleme ayrıştırıcıları

`PlanDocuments.Parse`:

- [ ] Bölme noktası, **çit dışındaki** `# Yol haritası` satırıdır. Çit içindeki aynı satır sayılmaz.
- [ ] Çit dışında bu satırdan birden çok varsa hata: "Mimar çıktısında birden çok `# Yol haritası` başlığı var."
- [ ] Metin biterken çit açık kalmışsa hata: "Mimar çıktısında kapanmamış kod çiti var."
- [ ] Mimari belge, bölme noktasından önceki, çit dışındaki ilk `# Mimari` satırından başlar; öncesindeki giriş metni atılır. Böyle bir satır yoksa bugünkü davranış kalır (bölme noktasından önceki bütün metin).
- [ ] `PlanDocumentTests`: `Preamble_before_the_plan_ends_up_in_the_architecture_document` tersine çevrilir (giriş cümlesi mimari belgeye girmez; belge `# Mimari` ile başlar). Yeni testler: çit içinde `# Yol haritası` ve ardından gerçek başlık; yalnız çit içinde başlık (hata: başlık yok); iki gerçek başlık; kapanmamış çit; `# Mimari` olmayan çıktı (eski davranış). `plan-ornek.md` testi değişmeden geçer.

`ReviewDocuments.Mergeable`:

- [ ] Çit içindeki "Hüküm:" satırı sayılmaz. Kapanmamış çitten sonraki satırlar çit içidir (hüküm oradaysa sonuç `null`, yani birleştirilemez).
- [ ] `ReviewDocumentTests`: çit içinde "Hüküm: birleştirilebilir", çit dışında hüküm yok → `null`; çit içinde "birleştirilebilir", çit dışında "düzeltme gerekli" → `false`; çit içinde "düzeltme gerekli", çit dışında "birleştirilebilir" → `true`; kapanmamış çitten sonra hüküm → `null`. Mevcut testler değişmeden geçer.
- [ ] `BlockingFindings` değişmez.

## Görev 3: görev tanımında `## Kabul ölçütleri` zorunlu

- [ ] `TaskDocument.Extract`, belgenin başlığından sonra çit dışında tam `## Kabul ölçütleri` satırını ve altında, bir sonraki çit dışı `## ` satırına ya da metnin sonuna dek en az bir boş olmayan satırı arar. Yoksa `null` döner.
- [ ] `JobWorker.SpecFormatMessage` metni bu şartı da söyler (Türkçe, tek cümle eklenir). Başka satır değişmez.
- [ ] `TaskDocumentTests`: bölüm yok → ret; bölüm yalnız çit içinde → ret; bölüm boş (hemen ardından başka `## ` ya da metnin sonu) → ret; bölüm dolu → kabul; bölüm belgenin sonunda dolu → kabul. Mevcut pozitif testlerin örnek metinlerine bölüm eklenir; negatif testlerin ret nedeni değişmemelidir (her birinde bölüm bulunmalı ki ret, sınanan nedenden gelsin).
- [ ] Bu şart yüzünden kırılan öteki testlerin (ör. `JobWorker` testleri) örnek görev metinlerine bölüm eklenir; beklentiler değişmez. Değişen dosyalar rapora yazılır.

## Görev 4: teslim

- [ ] Üç denetim yeşil; test sayısı (önce ve sonra) rapora yazılır.
- [ ] Rapor "bitti"; taslak PR açılır; issue'ya tek satır yazılır; durulur.

## Kabul

Mimar farkı ve raporu okur, `dotnet test`'i kendi kopyasında koşar ve plan tablosundaki her kuralın testini tek tek arar. Sınıf içi iş olduğu için ayrı denetçi turu zorunlu değildir; denetçi örnekleyerek bakabilir. Birleştirme kurucuda ya da Y-008 şartlarıyla denetçide.
