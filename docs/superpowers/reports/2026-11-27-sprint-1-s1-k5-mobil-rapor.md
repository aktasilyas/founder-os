# SPRINT-1 / S1: K5 sözleşmesi, ilerleme çubuğu, D12, D13 (mobil) — rapor

Plan: `docs/superpowers/plans/2026-11-27-sprint-1-s1-k5-mobil.md` (blob `edbf0ee`). Issue #30. Dal: `is/30-s1-k5-mobil`, taban `4a755f8`. Uygulayan: Claude Code (Y-010).

## Durum
**Sürüyor.** Kapılar tuttu; görevler alt ajanlarla, her görevden sonra bağımsız inceleme ile uygulanıyor.

## Kaldığı yer
- Son biten görev: Görev 5 (D13 yol haritası ekranı).
- Sıradaki görev: Görev 4 (D12 proje ekranı; D13 yolu ve `featureProgress` hazır).
- Yarım iş: yok.

## Görevler

| Görev | Durum | Commit | Test |
|---|---|---|---|
| 1 Alan modeli ve çözümleme | bitti | `9c16d74` | 892 test yeşil (15 yeni: `team_k5_decoding_test.dart`) |
| 2 Geçit | bitti | `6193ecf` | 899 test yeşil (7 yeni: `http_team_gateway_test.dart` yol haritası uçları) |
| 3 İlerleme çubuğu | bitti | `4e79b58` | 914 test yeşil (yeni: 8 alan, 7 bileşen testi) |
| 5 D13 yol haritası ekranı | bitti | | 933 test yeşil (18 yeni: `feature_progress_test.dart` 9, `roadmap_screen_test.dart` 9; yeni golden `D13.png`) |
| 4 D12 proje ekranı, yapım | sırada | | |
| 6 Teslim | sırada | | |

## Plandan sapmalar
- **Görev sırası 5 → 4.** Görev 4'ün testi "Tümü (n)" düğmesinin D13'e gitmesini istiyor; D13 yolu (`/proje/:id/yol-haritasi`) Görev 5'te ekleniyor. Görev 5 önce uygulanır, Görev 4 var olan yola bağlanır. İçerik değişmez.
- **Yeni enum değerleri ve sunum.** `TeamStage.plan`/`spec` ve `TeamJobStatus.revised` eklenince sunumdaki tam kapsamlı `switch`'ler derlenmez; Görev 1 bu `switch`'lere izinli dosyalar içinde en küçük eklemeyi yapar.
- **`gate` alanı metin kalır.** `lib/presentation/today/**` (kapalı) `project.gate`'i metin olarak kullanıyor; kapı türü (`kapsam`, `plan`, `birlestirme`, `unknown`) ayrı bir türetilmiş alanla verilir.
- **"Düzelt" çağrısı ayrı metot.** Geçitteki `decide` aynı kalır; `action: "revise"` için ayrı `revise(jobId, note)` eklenir (S2 kullanır).

- Görev 3: `StageProgress` yeni alanlarla genişledi (`total`, `kind`, `item`, `itemTitle`, `step`, `allMerged`); eski kurucu aynı kaldı. Yol haritasız `merged` proje (aşaması ne olursa olsun) eski altı parçalı çubuğu korur. Adım noktaları 6 dp çaplıdır (`AppStageBar.height`; tema dosyası kapalı). D1 kartı eski projelerde de alt yazı gösterir.
- Görev 5: "Çıkar" onay sayfası alt sayfa olarak açılır (`showConfirmSheet`); "Çıkar" metin düğmesi 48 dp dokunma alanı taşıdığından bekleyen satırlar tasarım görselinden biraz daha ayrık durur. Etiketler satırın en çok %55'ini alır, sığmazsa alta sarar.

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

- Görev 3: `test/presentation/team/projects_screen_test.dart` (aşama çubuğu ve alt satır): kapsam ve araştırma projeleri artık üç parçalı; beklenen parça sayısı 12 → 6, alt yazılar `2/6 · Kapsam` → `2/3 · Kapsam`, `1/6 · Araştırma` → `1/3 · Araştırma`.
- Görev 3 goldenlar (`mobile/test/goldens/`): `D1.png` (karta alt yazı eklendi), `D1-320dp.png`, `D1-takildi.png`, `D2.png` (kapsam kartı 3 parça), `D3-durduruldu.png`, `D4.png`, `D4-ozetsiz.png`, `D8.png`, `D8-sinir.png`, `D-parcalar.png`. Değişiklik yalnız çubuk parça sayısı ve alt yazı.

- Görev 5: mevcut hiçbir test ya da golden değişmedi; yeni golden `D13.png`, yeni testler `test/domain/team/feature_progress_test.dart` ve `test/presentation/team/roadmap_screen_test.dart`.

## Sorunlar
- Yok.

## Ertelenen bulgular
- D1 (Bugün) karar kartı ve durum satırı `plan` kapısını kapsam kapısı gibi adlandırıyor (`pending_decision_card.dart`, `office_status_row.dart`; `isMergeGate` yalnız birleştirmeyi ayırıyor). `today/**` bu pakette kapalı; S4'e.

## İlyas'tan beklenen
- Telefonda kabul S5'te.

## Mimara sorular
- Yok.
