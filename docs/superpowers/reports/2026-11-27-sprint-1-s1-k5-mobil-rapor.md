# SPRINT-1 / S1: K5 sözleşmesi, ilerleme çubuğu, D12, D13 (mobil) — rapor

Plan: `docs/superpowers/plans/2026-11-27-sprint-1-s1-k5-mobil.md` (blob `edbf0ee`). Issue #30. Dal: `is/30-s1-k5-mobil`, taban `4a755f8`. Uygulayan: Claude Code (Y-010).

## Durum
**Bitti — İlyas'ın kabulünü bekliyor.** Görev 1–6 bitti; her görev bağımsız incelemeden geçti, bütün dal için son inceleme ve tek düzeltme dalgası yapıldı. `origin/main` (`f645310`, S3 dahil) merge commit ile alındı; birleşik kodda üç denetim yeşil, debug APK derlendi. PR #33 taslak kalır; telefonda kabul S5'te.

## Kaldığı yer
- Son biten görev: Görev 6 (teslim). Son kod commit'i merge `922e36b`; ardından bu raporun commit'i.
- Sıradaki görev: yok. Mimarın incelemesi ve kurucunun kabulü bekleniyor.
- Yarım iş: yok.

## Görevler

| Görev | Durum | Commit | Test |
|---|---|---|---|
| 1 Alan modeli ve çözümleme | bitti | `9c16d74` | 892 test yeşil (15 yeni: `team_k5_decoding_test.dart`) |
| 2 Geçit | bitti | `6193ecf` | 899 test yeşil (7 yeni: `http_team_gateway_test.dart` yol haritası uçları) |
| 3 İlerleme çubuğu | bitti | `4e79b58` | 914 test yeşil (yeni: 8 alan, 7 bileşen testi) |
| 5 D13 yol haritası ekranı | bitti | `2c68137` | 933 test yeşil (18 yeni: `feature_progress_test.dart` 9, `roadmap_screen_test.dart` 9; yeni golden `D13.png`) |
| 4 D12 proje ekranı, yapım | bitti | `fbad6cf`, `04962b5` | 990 test yeşil (57 yeni: alan 26, sunum 30, golden `D12.png` 1); düzeltme turu (R11, R12) sonrası 1004 (14 yeni: `team_board_test.dart` 8, `roadmap_card_test.dart` 5, `project_detail_screen_test.dart` 1) |
| Son inceleme düzeltmeleri | bitti | `5674910` | 1006 test yeşil (otomatik birleştirmede yenileme, işin üst düzey `model` alanı, D13 "Çıkar" hizası, `rejected` → takıldı, tekrar eden kodun birleştirilmesi, D13 metin ölçeği 2.0) |
| 6 Teslim | bitti | `922e36b` (merge) | birleşik kodda 1041/1041 yeşil; format 0 değişiklik, analyze sıfır bulgu; `flutter build apk --debug` başarılı |

## Plandan sapmalar
- **Görev sırası 5 → 4.** Görev 4'ün testi "Tümü (n)" düğmesinin D13'e gitmesini istiyor; D13 yolu (`/proje/:id/yol-haritasi`) Görev 5'te ekleniyor. Görev 5 önce uygulanır, Görev 4 var olan yola bağlanır. İçerik değişmez.
- **Yeni enum değerleri ve sunum.** `TeamStage.plan`/`spec` ve `TeamJobStatus.revised` eklenince sunumdaki tam kapsamlı `switch`'ler derlenmez; Görev 1 bu `switch`'lere izinli dosyalar içinde en küçük eklemeyi yapar.
- **`gate` alanı metin kalır.** `lib/presentation/today/**` (kapalı) `project.gate`'i metin olarak kullanıyor; kapı türü (`kapsam`, `plan`, `birlestirme`, `unknown`) ayrı bir türetilmiş alanla verilir.
- **"Düzelt" çağrısı ayrı metot.** Geçitteki `decide` aynı kalır; `action: "revise"` için ayrı `revise(jobId, note)` eklenir (S2 kullanır).

- Görev 3: `StageProgress` yeni alanlarla genişledi (`total`, `kind`, `item`, `itemTitle`, `step`, `allMerged`); eski kurucu aynı kaldı. Yol haritasız `merged` proje (aşaması ne olursa olsun) eski altı parçalı çubuğu korur. Adım noktaları 6 dp çaplıdır (`AppStageBar.height`; tema dosyası kapalı). D1 kartı eski projelerde de alt yazı gösterir.
- Görev 5: "Çıkar" onay sayfası alt sayfa olarak açılır (`showConfirmSheet`); "Çıkar" metin düğmesi 48 dp dokunma alanı taşıdığından bekleyen satırlar tasarım görselinden biraz daha ayrık durur. Etiketler satırın en çok %55'ini alır, sığmazsa alta sarar.
- Görev 4: plan kapısı ara çözümle D4 kartının üçüncü türü olarak gelir ("Planı onaylıyor musun?", mimar satırı, "Mimari belgesinin tamamını oku" → D7 "Mimari"); D11 kutusu ve "Düzelt" yok (S2, F0-4). Kart türü önce `isPlanGate`, sonra `isMergeGate` ile seçilir; `isMergeGate` değişmedi.
- Görev 4: "Eşiği geçemeyen" kutusu birleştirme kartında doğrulama satırının altında, "Yazılan" kutusunun üstündedir; maddeler köprünün metniyle (kenar boşlukları kırpılır, boş madde atlanır), en çok 2 satır.
- Görev 4: `featureStatusTag`, `featureKindTag` ve sıra rozeti D13'ten `widgets/feature_parts.dart`'a taşındı (D12 ve D13 aynı türetmeyi kullanır). D13'teki elle satır yüksekliği (`18 / 13`, `14 / 11`) kaldırıldı: başlık `bodySmall` (13/19) SemiBold, özet `chip` (11/14) Regular.

## Kararlar (uygulayanın, plan ve belgede açık kalan yerler)
- İlerleme çubuğunda sıra = birleşen sayısı + 1 (süren iş varken), yoksa birleşen sayısı; parçalar konuma göre boyanır. Çıkarılan madde ve düzeltmelerin öne geçmesi rozet numarasıyla farka yol açabilir.
- Takım şeridi her zaman beş üyelidir; mimarın durumu `plan` ve `spec` işlerinin sonuncusundan. K4 projesinde mimar "Sırada" görünür.
- R11: süren madde varken (aşama görev tanımı-birleştirme arasında ve `active` madde var) mimar, geliştirici ve inceleyici yalnız o maddenin işlerine bakar (`spec`, `develop`, `review`); işi olmayan "Sırada". Araştırmacı ve şef proje düzeyinde kalır; süren madde yoksa (K4, iki madde arası, birleşmiş) son iş kuralı.
- R12: yol haritası kartı çizildiğinde (D12) fikir metni gizlenir; D3 ve diğer hâller fikri göstermeye devam eder.
- K4 köprüsü `roadmap` göndermezse `roadmap` `null` olur (boş değer değil); `features` boş, `usage` `null`.
- Yeni JSON alanları yoksa ya da bozuksa boş ya da `null` olur; bilinmeyen metin `unknown`.
- Ofis sahnesi dört masalı kalır (`today/**` kapalı); `plan` ve `spec` işleri durum satırında mimara bağlanır.
- D12'de yol haritası satırının oku da D13'ü açar.
- D12 kartının penceresi (`roadmapWindow`): çapa süren madde, yoksa son birleşen, o da yoksa ilk madde; başlangıç = çapa − 1, listenin başına ve sonuna dayanınca kayar. Kart yalnız "çalışıyor" dalında, plan sonrası aşamada (araştırma, kapsam, plan değil) ve görünen madde varken çizilir; "Tümü (n)" görünen madde sayısıdır.
- Akışta kendiliğinden birleştirme yalnız K5 metniyle ("<İş> ana dala birleştirildi.") öne çıkar; K4'ün "Ana dala birleştirildi." metni ve köprünün diğer durum satırları (sıraya alındı, başladı, iptal) eskisi gibi akışa girmez.
- Mimarın `plan` sonucu "Planı yazdı", plan kapısı "Kararını bekliyor: plan", kararlar "Planı onayladın" / "Planı reddettin"; "Düzeltme istendi" henüz ham metin (S2). Belgeler kartında "Mimari belgesi" kapsamla geliştirme arasında; görev tanımları listelenmez. Listede plan kapısı "Plan kararı".

## Değişen sözleşme testleri ve goldenlar
- Görev 1: mevcut hiçbir test ya da golden değişmedi; yeni dosya `test/domain/team/team_k5_decoding_test.dart`, fikstür `test/support/team_k5_fixture.dart`.

- Görev 2: mevcut hiçbir test ya da golden değişmedi; `FakeTeamGateway` yeni metotları kaydeder (`dropCalls`, `dropFailure`, `addRequestCalls`, `reviseCalls`).

- Görev 3: `test/presentation/team/projects_screen_test.dart` (aşama çubuğu ve alt satır): kapsam ve araştırma projeleri artık üç parçalı; beklenen parça sayısı 12 → 6, alt yazılar `2/6 · Kapsam` → `2/3 · Kapsam`, `1/6 · Araştırma` → `1/3 · Araştırma`.
- Görev 3 goldenlar (`mobile/test/goldens/`): `D1.png` (karta alt yazı eklendi), `D1-320dp.png`, `D1-takildi.png`, `D2.png` (kapsam kartı 3 parça), `D3-durduruldu.png`, `D4.png`, `D4-ozetsiz.png`, `D8.png`, `D8-sinir.png`, `D-parcalar.png`. Değişiklik yalnız çubuk parça sayısı ve alt yazı.

- Görev 5: mevcut hiçbir test ya da golden değişmedi; yeni golden `D13.png`, yeni testler `test/domain/team/feature_progress_test.dart` ve `test/presentation/team/roadmap_screen_test.dart`.

- Görev 4 testleri (sözleşmesi değişen): `test/domain/team/team_board_test.dart` — "dört rol" → "beş rol" (sırada `mimar`), şef sonrası sıra kaydı (geliştirici `board[2]` → `board[3]`, inceleyici `board[3]` → `board[4]`); `test/presentation/team/project_detail_screen_test.dart` — "takım şeridi dört rolü" → "beş rolü" (mimar şefle geliştirici arasında, "Sırada" sayısı 1 → 2), metin ölçeği 2.0 testine D12 ve plan kapısı projeleri eklendi. `test/presentation/team/activity_l10n_test.dart` tablosu yeni türlerle genişledi (eski satırlar aynı). Fikstür `test/support/team_details.dart` genişledi (`job` `featureSeq`/`quality`, `project` `features`/`roadmap`, `event` `featureSeq`, `buildingProject`, `planGateProject`, `planDoc`).
- Görev 4 goldenlar: yeni `D12.png`; yeniden üretilen `D3.png` (takım şeridi beş üye, mimar "Sırada") ve `D13.png` (satır başlığının yüksekliği 18 → 19). Başka golden değişmedi.
- Görev 4 düzeltme turu (R11, R12): `team_board_test.dart` — `teamBoard` artık olay listesi almıyor (bütün çağrılar tek argümanlı; olay yardımcısı kaldırıldı), süren madde tablosu eklendi; `project_detail_screen_test.dart` — 320 dp testi şeridin genişliğini (280) ve her adın sütuna sığdığını denetler, K4 testi fikrin göründüğünü, plan aşaması testi kartsız fikri denetler; fikstürler (`buildingProject`, D12 golden) birleşen maddenin tam zincirini (inceleme dahil) taşır. Yeniden üretilen golden: `D12.png` (fikir yok, akışın iki satırı tam, inceleyici "Sırada").
- Son inceleme turu: `D13.png` yeniden üretildi ("Çıkar" satırına yaklaştı, bekleyen satırlar arası boşluk kısaldı). Sözleşmesi değişen test yok; `TeamJob.model` artık işin üst düzey `model` alanı (`usage.model` ayrı); `feature_progress_test.dart` "takıldı" satırına `rejected` eklendi; `roadmap_screen_test.dart` metin ölçeği 2.0 testi, `project_detail_notifier_test.dart` otomatik birleştirme testi yeni.
- Görev 6: `origin/main` birleştirmesi (S3: `doc_summary.dart`, `projects_screen.dart` ve testleri) çakışmasız; hiçbir golden yeniden üretilmedi, birleşik kodda bütün goldenlar tuttu.

## Teslim (Görev 6)
- `git fetch origin`; `origin/main` (`f645310`) merge commit ile alındı (`922e36b`), çakışma yok.
- Birleşik kodda (`mobile/`): `dart format --set-exit-if-changed lib test` → 224 dosya, 0 değişiklik; `flutter analyze` → "No issues found!"; `flutter test` → **1041/1041** ("All tests passed!").
- `flutter build apk --debug` → `app-debug.apk` derlendi (telefona kurulmadı; kurulum S5'te kurucunun).
- Kapsam: fark yalnız izinli dosyalarda. `lib/data/db/**`, `pubspec.yaml`, `pubspec.lock`, `doc_summary.dart`, `projects_screen.dart`, `projects_screen_refresh_test.dart`, `presentation/theme/**` ve `presentation/today/**` (`active_project_card.dart` dışında) bu dalda değişmedi; `test/goldens/failures/**` commit edilmedi.
- `git diff --stat origin/main...HEAD` (rapor commit'inden önce):

```
 docs/superpowers/reports/2026-11-27-sprint-1-s1-k5-mobil-rapor.md |  76 +++++++++++
 mobile/lib/app/router.dart                                        |   7 +
 mobile/lib/data/team/http_team_gateway.dart                       |  33 +++++
 mobile/lib/domain/team/activity_text.dart                         |  58 ++++++--
 mobile/lib/domain/team/feature_progress.dart                      | 136 +++++++++++++++++++
 mobile/lib/domain/team/feed_highlights.dart                       |  10 +-
 mobile/lib/domain/team/merge_gate.dart                            |   7 +
 mobile/lib/domain/team/office_state.dart                          |   1 +
 mobile/lib/domain/team/roadmap.dart                               |  51 +++++++
 mobile/lib/domain/team/stage_progress.dart                        | 152 +++++++++++++++++++--
 mobile/lib/domain/team/team_board.dart                            |  65 ++++++---
 mobile/lib/domain/team/team_decoding.dart                         | 148 +++++++++++++++++++++
 mobile/lib/domain/team/team_event.dart                            |   4 +
 mobile/lib/domain/team/team_gateway.dart                          |  16 +++
 mobile/lib/domain/team/team_job.dart                              |  42 +++++-
 mobile/lib/domain/team/team_project.dart                          |  27 +++-
 mobile/lib/domain/team/usage.dart                                 |  67 ++++++++++
 mobile/lib/l10n/app_localizations.dart                            | 228 +++++++++++++++++++++++++++++++
 mobile/lib/l10n/app_localizations_tr.dart                         | 140 +++++++++++++++++++
 mobile/lib/l10n/app_tr.arb                                        | 229 ++++++++++++++++++++++++++++++++
 mobile/lib/presentation/team/activity_l10n.dart                   |  32 +++--
 mobile/lib/presentation/team/all_steps_screen.dart                |   8 ++
 mobile/lib/presentation/team/document_screen.dart                 |   4 +-
 mobile/lib/presentation/team/failure_text.dart                    |  21 +++
 mobile/lib/presentation/team/project_detail_notifier.dart         |  15 ++-
 mobile/lib/presentation/team/project_detail_screen.dart           |  60 +++++----
 mobile/lib/presentation/team/roadmap_screen.dart                  | 286 +++++++++++++++++++++++++++++++++++++++
 mobile/lib/presentation/team/team_text.dart                       |  13 +-
 mobile/lib/presentation/team/widgets/agent_avatar.dart            |  14 +-
 mobile/lib/presentation/team/widgets/decision_card.dart           | 156 ++++++++++++++++------
 mobile/lib/presentation/team/widgets/documents_card.dart          |   4 +-
 mobile/lib/presentation/team/widgets/feature_parts.dart           |  97 ++++++++++++++
 mobile/lib/presentation/team/widgets/highlight_feed.dart          |  36 ++---
 mobile/lib/presentation/team/widgets/now_card.dart                |  10 +-
 mobile/lib/presentation/team/widgets/project_card.dart            |  14 +-
 mobile/lib/presentation/team/widgets/roadmap_card.dart            | 123 +++++++++++++++++
 mobile/lib/presentation/team/widgets/section_heading.dart         |  50 +++++++
 mobile/lib/presentation/team/widgets/stage_segments.dart          | 165 +++++++++++++++++++----
 mobile/lib/presentation/team/widgets/team_strip.dart              |   7 +-
 mobile/lib/presentation/today/widgets/active_project_card.dart    |   5 +-
 mobile/test/data/team/http_team_gateway_test.dart                 |  93 +++++++++++++
 mobile/test/domain/team/activity_text_test.dart                   | 128 ++++++++++++++++++
 mobile/test/domain/team/feature_progress_test.dart                | 230 ++++++++++++++++++++++++++++++++
 mobile/test/domain/team/feed_highlights_test.dart                 |  29 ++++
 mobile/test/domain/team/gate_and_tool_rules_test.dart             |  20 +++
 mobile/test/domain/team/office_state_test.dart                    |  16 +++
 mobile/test/domain/team/stage_progress_test.dart                  | 209 +++++++++++++++++++++++++++++
 mobile/test/domain/team/team_board_test.dart                      | 252 ++++++++++++++++++++++++++++++-----
 mobile/test/domain/team/team_k5_decoding_test.dart                | 216 ++++++++++++++++++++++++++++++
 mobile/test/goldens/D-parcalar.png                                | Bin 70401 -> 70347 bytes
 mobile/test/goldens/D1-320dp.png                                  | Bin 204588 -> 207247 bytes
 mobile/test/goldens/D1-takildi.png                                | Bin 238553 -> 241363 bytes
 mobile/test/goldens/D1.png                                        | Bin 260907 -> 262956 bytes
 mobile/test/goldens/D12.png                                       | Bin 0 -> 139348 bytes
 mobile/test/goldens/D13.png                                       | Bin 0 -> 101153 bytes
 mobile/test/goldens/D2.png                                        | Bin 111214 -> 110896 bytes
 mobile/test/goldens/D3-durduruldu.png                             | Bin 85729 -> 85609 bytes
 mobile/test/goldens/D3.png                                        | Bin 121433 -> 124799 bytes
 mobile/test/goldens/D4-ozetsiz.png                                | Bin 90689 -> 90558 bytes
 mobile/test/goldens/D4.png                                        | Bin 112483 -> 112354 bytes
 mobile/test/goldens/D8-sinir.png                                  | Bin 85783 -> 85448 bytes
 mobile/test/goldens/D8.png                                        | Bin 109420 -> 109056 bytes
 mobile/test/goldens/screens_golden_test.dart                      | 304 ++++++++++++++++++++++++++++++++++++++++++
 mobile/test/presentation/team/activity_l10n_test.dart             |  46 +++++++
 mobile/test/presentation/team/all_steps_screen_test.dart          |  26 ++++
 mobile/test/presentation/team/project_detail_notifier_test.dart   |  27 ++++
 mobile/test/presentation/team/project_detail_screen_test.dart     | 332 +++++++++++++++++++++++++++++++++++++++++++++-
 mobile/test/presentation/team/projects_screen_test.dart           |   6 +-
 mobile/test/presentation/team/roadmap_screen_test.dart            | 249 ++++++++++++++++++++++++++++++++++
 mobile/test/presentation/team/team_text_test.dart                 |  38 ++++++
 mobile/test/presentation/team/widgets/agent_avatar_test.dart      |  11 ++
 mobile/test/presentation/team/widgets/roadmap_card_test.dart      |  90 +++++++++++++
 mobile/test/presentation/team/widgets/stage_segments_test.dart    | 156 ++++++++++++++++++++++
 mobile/test/support/fake_team.dart                                |  48 +++++++
 mobile/test/support/team_details.dart                             | 142 ++++++++++++++++++++
 mobile/test/support/team_k5_fixture.dart                          | 146 ++++++++++++++++++++
 76 files changed, 5201 insertions(+), 230 deletions(-)
```

## Sorunlar
- Yok.

## Ertelenen bulgular
- D1 (Bugün) karar kartı ve durum satırı `plan` kapısını kapsam kapısı gibi adlandırıyor (`pending_decision_card.dart`, `office_status_row.dart`; `isMergeGate` yalnız birleştirmeyi ayırıyor). `today/**` bu pakette kapalı; S4'e.
- `today_notifier.dart` olay dinleyicisinde de aynı boşluk var: son maddenin otomatik birleştirmesi aynı aşamada tek bir `kopru` durum olayıyla bittiği için Bugün ekranı yenilenmiyor (D12'de düzeltildi). `today/**` kapalı; S4'e.

## İlyas'tan beklenen
- PR #33'ün birleştirilmesi (mimar incelemesinden sonra).
- Telefonda kabul S5'te: K5 projesini plan onayına kadar götürmek, yapımı D12'de izlemek, D13'te bekleyen bir işi çıkarmak.

## Mimara sorular
- D1 "Senden beklenen" kartı plan kapısında artık "Plan kararı" etiketiyle ama "Şef kapsamı yazdı." cümlesiyle görünüyor (`pending_decision_card.dart`); durum satırı "Kapsam kararı" diyor (`office_status_row.dart`). `today/**` bu pakette kapalı; S5 telefon kabulünden önce S4'te düzeltilmeli.
- Plan kapısındaki belge bağlantısı `cikti/mimari.md` değil plan işinin `result` metnini (mimarın bütün iletisi: Mimari, Yol haritası, Kararlar) açıyor; D11 gelene dek bilerek bırakıldı.
