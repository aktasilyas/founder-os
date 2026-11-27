# SPRINT-1 / S1: K5 sözleşmesi, ilerleme çubuğu, D12, D13 (mobil) — rapor

Plan: `docs/superpowers/plans/2026-11-27-sprint-1-s1-k5-mobil.md` (blob `edbf0ee`). Issue #30. Dal: `is/30-s1-k5-mobil`, taban `4a755f8`. Uygulayan: Claude Code (Y-010).

## Durum
**Sürüyor.** Kapılar tuttu; görevler alt ajanlarla, her görevden sonra bağımsız inceleme ile uygulanıyor.

## Kaldığı yer
- Son biten görev: Görev 2 (geçit).
- Sıradaki görev: Görev 3 (ilerleme çubuğu).
- Yarım iş: yok.

## Görevler

| Görev | Durum | Commit | Test |
|---|---|---|---|
| 1 Alan modeli ve çözümleme | bitti | `9c16d74` | 892 test yeşil (15 yeni: `team_k5_decoding_test.dart`) |
| 2 Geçit | bitti | | 899 test yeşil (7 yeni: `http_team_gateway_test.dart` yol haritası uçları) |
| 3 İlerleme çubuğu | sırada | | |
| 5 D13 yol haritası ekranı | sırada | | |
| 4 D12 proje ekranı, yapım | sırada | | |
| 6 Teslim | sırada | | |

## Plandan sapmalar
- **Görev sırası 5 → 4.** Görev 4'ün testi "Tümü (n)" düğmesinin D13'e gitmesini istiyor; D13 yolu (`/proje/:id/yol-haritasi`) Görev 5'te ekleniyor. Görev 5 önce uygulanır, Görev 4 var olan yola bağlanır. İçerik değişmez.
- **Yeni enum değerleri ve sunum.** `TeamStage.plan`/`spec` ve `TeamJobStatus.revised` eklenince sunumdaki tam kapsamlı `switch`'ler derlenmez; Görev 1 bu `switch`'lere izinli dosyalar içinde en küçük eklemeyi yapar.
- **`gate` alanı metin kalır.** `lib/presentation/today/**` (kapalı) `project.gate`'i metin olarak kullanıyor; kapı türü (`kapsam`, `plan`, `birlestirme`, `unknown`) ayrı bir türetilmiş alanla verilir.
- **"Düzelt" çağrısı ayrı metot.** Geçitteki `decide` aynı kalır; `action: "revise"` için ayrı `revise(jobId, note)` eklenir (S2 kullanır).

## Kararlar (uygulayanın, plan ve belgede açık kalan yerler)
- İlerleme çubuğunda sıra = birleşen sayısı + 1 (süren iş varken), yoksa birleşen sayısı; parçalar konuma göre boyanır. Çıkarılan madde ve düzeltmelerin öne geçmesi rozet numarasıyla farka yol açabilir.
- Takım şeridi her zaman beş üyelidir; mimarın durumu `plan` ve `spec` işlerinin sonuncusundan. K4 projesinde mimar "Sırada" görünür.
- K4 köprüsü `roadmap` göndermezse `roadmap` `null` olur (boş değer değil); `features` boş, `usage` `null`.
- Yeni JSON alanları yoksa ya da bozuksa boş ya da `null` olur; bilinmeyen metin `unknown`.
- Ofis sahnesi dört masalı kalır (`today/**` kapalı); `plan` ve `spec` işleri durum satırında mimara bağlanır.
- D12'de yol haritası satırının oku da D13'ü açar.

## Değişen sözleşme testleri ve goldenlar
- Görev 1: mevcut hiçbir test ya da golden değişmedi; yeni dosya `test/domain/team/team_k5_decoding_test.dart`, fikstür `test/support/team_k5_fixture.dart`.

- Görev 2: mevcut hiçbir test ya da golden değişmedi; `FakeTeamGateway` yeni metotları kaydeder (`dropCalls`, `dropFailure`, `addRequestCalls`, `reviseCalls`).

## Sorunlar
- Yok.

## Ertelenen bulgular
- D1 (Bugün) karar kartı ve durum satırı `plan` kapısını kapsam kapısı gibi adlandırıyor (`pending_decision_card.dart`, `office_status_row.dart`; `isMergeGate` yalnız birleştirmeyi ayırıyor). `today/**` bu pakette kapalı; S4'e.

## İlyas'tan beklenen
- Telefonda kabul S5'te.

## Mimara sorular
- Yok.
