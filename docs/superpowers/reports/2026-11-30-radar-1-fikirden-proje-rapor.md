# RADAR-1 raporu: kabul edilen fikirden tek dokunuşla proje

Plan: `docs/superpowers/plans/2026-11-30-radar-1-fikirden-proje.md` · Issue #126 · Dal `is/126-radar-1` · Uygulayan: Claude Code (Sonnet 5.5), tek oturum.

Başlangıç: 30 Kasım 2026, 08:41 UTC. Taban `90581e0`.

## Durum

Sürüyor.

## Kaldığı yer

Görev 2 (ekran) bitti. Sıradaki: Görev 3 (teslim denetimleri).

## Plandan sapmalar

- Domain Türkçe cümle kurmaz (`KURALLAR.md` ek 8): "Karar gerekçesi: …" ve "Araştırma özeti: …" satırları `projectSeed`'e l10n'dan işlev olarak verilir (`rationaleLine`, `summaryLine`). Planın imzası `projectSeed(idea, decision, briefSummary?)` bu iki parametreyle genişledi.
- Kırpma işareti: plan "kelime ortasında kesilirse '…'" der. Kırpılan her metne "…" eklenir (işaret sayıma dahil, sondaki boşluk atılır); kırpıldığı kullanıcıya her durumda görünsün diye. Kesme vekil çiftini bölmez (denetçi notu 3).

- Ekran, araştırma özetini düğmeye dokununca depodan okur (`BriefRepository.current`); yalnız güncel dosyanın durumu `accepted` ise kullanılır. Okuma hata verirse özetsiz açılır (denetçi notu 1). Düğme yalnız fikir `go` durumunda ve geçerli kararın hükmü `go` iken görünür.
- `new_project_sheet.dart` 80 ve 8000 sınırlarını yeni `project_seed.dart` sabitlerinden alır (tek kaynak); değerler aynı.

## Sorunlar

Yok.

## Ertelenen bulgular

- Dosya okuma hatasında özetsiz açılış kodda var (`on Object`), widget testi yok: `AppHarness` depo sağlayıcısını sabit geçersiz kılıyor; hata veren depo için ayrı düzen gerekir.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
