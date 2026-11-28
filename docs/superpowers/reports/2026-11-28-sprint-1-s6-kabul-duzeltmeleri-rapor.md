# SPRINT-1 / S6: kabul koşusu düzeltmeleri — rapor

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s6-kabul-duzeltmeleri.md` · Issue #46 · Dal `is/46-s6-kabul-duzeltmeleri` · Uygulayan: Claude Code (Opus 5.5), CTO başlattı (Y-011).

## Durum

Sürüyor.

## Kaldığı yer

- Başlangıç: `3cdca60` (`origin/main`). Kapılar tuttu: plan blob `fc3c595`, onaylanan commit `eb6f844` `main`'in atası, `bridge/` ve `mobile/` tabanı değişmemiş, ağaç temiz.
- Görev 1 (K2): `dd65233`.
- Görev 2 (K1): `02fa524`.
- Son biten görev: Görev 3 (K3, mobil).
- Sıradaki görev: Görev 4 (teslim).

## Görevler

### Görev 1: K2, "değişiklik yok" yolunda dalda kal

- `JobWorker.cs` `CompleteAsync` (`Stage.Develop`): `CommitAllAsync` `false` dönünce `main`'e geçiş kaldırıldı; klasör geliştirme dalında kalır, ileti aynı (`FailureMessages.NoChanges`).
- Yeni test (gerçek git): `Fix_without_changes_stays_on_the_branch_with_a_clean_tree_and_retry_runs_with_real_git` (`JobWorkerFeatureLoopTests.cs`). İlk geliştirme `.gitignore` (`uretilen/`) ve yok sayılan bir üretilmiş dosya ekler; doğrulama kırmızı; düzeltme koşusu (`verifyFix`) hiçbir şey değiştirmez → iş `NoChanges` ile düşer; `git status --porcelain` boş, geçerli dal geliştirme dalı; `RetryOf` ile açılan iş aynı dalda `done` olur. Düzeltmeden önce kırmızıydı (`Expected: "ozellik/01-…" Actual: "main"`).
- Var olan test `Develop_without_changes_fails_and_review_is_not_created` yeni davranışa göre güncellendi (dal `main` değil, geliştirme dalı).
- Öteki `main`'e dönen yollar okundu: `RunStageAsync` (araştırma, kapsam, plan, görev tanımı aşamaları; temizlik denetiminden sonra `main`'e geçer), `MergeAsync` (birleştirme için `main`'e geçer). Kurtarma yolu (`SaveInterruptedAsync`) `main`'e dönmüyor, dalda kalıyor; var olan `Startup_saves_interrupted_develop_on_branch_and_stays_there` testi bunu sınıyor. Aynı kusuru taşıyan başka yol bulunmadı; kod değişmedi.
- README "Yeniden deneme ve kurtarma": (1) kirli ağaçta `retry` için yanlış cümle (`201` + iş hemen düşer) koddaki davranışa (`JobEndpoints.RetryAsync`, `409`; test `Retry_on_a_dirty_tree_is_refused_and_creates_no_job`) ve uç tablosundaki `retry` satırına göre düzeltildi; uç satırı zaten doğruydu, değişmedi. (2) Kurtarma cümlesindeki "klasör `main`'e döner" koda göre "klasör dalda kalır" oldu. (3) "Değişiklik yok" maddesine dalda kalma ve `retry` eklendi.
- Denetimler: `dotnet format --verify-no-changes` 0, `dotnet build -warnaserror` 0 hata, `dotnet test` 827/827 geçti.

### Görev 2: K1, rol metni dosya silmeyi istemesin

- Y-013 `main`'de (`YETKILER.md` satır Y-013) ve geçerli; yalnız iki dosya değişti.
- `bridge/roles/gelistirici.md`: "Çalışma biçimi" 1. maddeye şablonun örnek kodunu ve testini üzerine yazarak değiştirme ve eski sınıfa başvuran test bırakmama; "Sınırlar"da test kuralına "örnek testin yerine gerçek test yazmak bu kuralı çiğnemez" cümlesi; yeni madde: dosya silemezsin, içeriği geçerli ve derlenen içerikle değiştir, görev tanımı silme ya da taşıma istiyorsa böyle yap ve "Açık kalan"a yaz. Üç satır değişti ya da eklendi.
- `bridge/roles/mimar-gorev.md`: "Kabul ölçütleri"ne tek satır: ölçüt dosya silmeyi ya da taşımayı isteyemez; "örnek kalmaz" yerine "örnek ekranın ve testinin yerini … alır".
- Araç izinleri, `StageProfile` ve öteki roller değişmedi (`JobWorkerTests` 264–265. satırlardaki geliştirici araç ve izin listesi testi aynen geçiyor).
- İçerik testi yok: `bridge/tests` içinde rol dosyalarının metnini sınayan test bulunmadı; var olanlar dosyaların varlığını (`BridgeOptionsTests`) ve sistem istemi biçimini (`System_prompt_is_rules_blank_line_role_without_bom`) sınıyor, ikisi de geçiyor. Plan gereği yeni içerik testi eklenmedi.
- Denetimler: format 0, build 0 uyarı 0 hata, `dotnet test` 827/827.

### Görev 3: K3, takılı projede yol haritası (mobil)

- `project_detail_screen.dart` `_content`: yol haritası kartının koşulu `gate == null && phase != stopped && showsRoadmapCard(project)` oldu. Takılı projede hata kartının altında, birleşmiş projede belgeler kartının üstünde çizilir; "çalışıyor" dalında yeri aynı ("Şu an" altında). Kapıda ve durdurulmuş projede çizilmez. R12 (kart varken fikir gizli) aynı `roadmap` bayrağıyla korunur; takılı projede fikir zaten gizliydi.
- Birleşmiş proje: bugün D13'e yol yoktu (kart `finished` iken çizilmiyordu); istek zinciri yeniden başlatabildiği için kart orada da çizildi (plan "birleşmiş projede yol yoksa çiz").
- `canRequest` değişmedi; D13'te takılan madde S1'deki "Takıldı" etiketiyle görünüyor.
- M2: `usage_summary.dart` `FeatureUsage.stuck` (süren maddenin son işi `failed`, `cancelled` ya da `rejected`; `FeatureStatus.stuck` ile aynı kural; durumu usage taşımayan işler dahil maddenin son işi belirler). `usage_screen.dart` satırda "takıldı" yazar, rozet `FeatureStatus.stuck` tonunda. Yeni ARB: `usageStuck`.
- M1: `durationText` bir dakikadan kısa süre için "1 dk'dan az" döner (yeni ARB `teamDurationUnderMinute`). Kullanıldığı öteki yer D17 "İşe göre" satırı; orada da bir dakikadan kısa süre artık "1 dk'dan az". D17'deki sıfır süre kuralı (özet "0 dk", satırda süre yok) durur; testi değişmeden geçiyor.
- Yeni testler: `project_detail_screen_test.dart` "S6 takılı projede yol haritası" grubu (kart ve "Tümü (5)" hata kartının altında ve D13'ü açar; D13'te "Çıkar" ve "İstek ekle" istek gönderir; yol haritasız K4 takılı projede kart yok; durdurulmuşta yok; birleşmişte var ve D13 açılır; birleştirme kapısında karar kartı var, yol haritası kartı yok; "Şu an" 59 sn "1 dk'dan az", 60 sn "1 dk"; metin ölçeği 2.0 ve 320 dp'de taşma yok). `usage_summary_test.dart` takılı madde tablosu, `usage_screen_test.dart` "430 bin token · takıldı", `team_text_test.dart` süre sınırları. Test kurucuları: `buildingProject(phase:)` (takılıda süren maddenin geliştirmesi düşer), `faturaUsageProject(phase: failed)` süren işi düşmüş yapar.
- Kırmızı görüldü: yeni 8 test düştü ve `usage_summary_test.dart` derlenmedi (`stuck` yok); sonra yeşil. Bir beklenti düzeltildi: takılı projede "Takıldı" metni iki yerde (başlık etiketi ve kartta takılan madde), `findsNWidgets(2)`.
- Golden: yeni `test/goldens/D6-yol-haritasi.png` (takılı, yol haritalı proje). Var olan golden'ların hiçbiri değişmedi (`D6.png`, `D1.png`, `D1-*.png` dahil; D6 örneğinin yol haritası yok).
- Denetimler: `dart format --set-exit-if-changed lib test` 0, `flutter analyze` sıfır bulgu, `flutter test` 1144/1144.

## Plandan sapmalar

Yok.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

S6 bitince S5 tekrarı (issue #44 düzeni; 11–14. ve 17. satırlar).

## Mimara sorular

Yok.
