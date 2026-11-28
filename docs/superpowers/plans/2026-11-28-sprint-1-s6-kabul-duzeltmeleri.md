# SPRINT-1 / S6: kabul koşusu düzeltmeleri (K1, K2, K3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** S5 kabul koşusunda zinciri ilk işte durduran üç kusur kapanır; koşu yeniden yapıldığında bir iş kendiliğinden birleşebilir ve listenin 11–14. satırları denenebilir.

**Kaynak:** S5 raporu `docs/superpowers/reports/2026-11-28-sprint-1-s5-kabul-kosusu-rapor.md` (PR #45), issue #44. Kök nedenler mimar tarafından kodda doğrulandı (aşağıda dosya ve satırla).

**Architecture:** Üç küçük, bağımsız düzeltme; tek paket, tek PR. Köprüde bir satırlık davranış düzeltmesi ve iki rol dosyasında metin; mobilde takılı projede yol haritasına erişim. Sözleşme (API), şema ve izinler değişmez.

**Tech Stack:** .NET 8 (köprü), Flutter (mobil). Yeni paket yok.

## Hazır seçenekler (K-028)

Bu paket yeni yetenek getirmiyor; kabul edilmiş kodda üç kusur düzeltiyor. Değerlendirilen ve seçilmeyen yol: geliştiriciye dosya silme aracı ya da `git rm` izni vermek (K1). Seçilmedi: ajanın izinlerini genişletir, güvenlik incelemesi ister; aynı sonuç rol metniyle (silmek yerine üzerine yazmak) izin genişletmeden alınıyor.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-28-sprint-1-s6-kabul-duzeltmeleri-rapor.md`; her görevden sonra güncelle, commit et, dala push et (`git push -u origin <dal>`; uzak ucu `git ls-remote` ile doğrula), issue'ya tek satır yaz. Rapora adres, kullanıcı yolu ve belirteç yazılmaz.
- Köprü görevi `bridge/` içinde üçü yeşilken biter: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`. Mobil görev `mobile/` içinde: `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`. `dotnet test` ile `flutter test` aynı anda koşulmaz.
- **İzinli dosyalar** (yalnız bunlara yazılır):
  - `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (yalnız Görev 1'deki davranış)
  - `bridge/tests/FounderOs.Bridge.Tests/**`
  - `bridge/README.md` (yalnız "Yeniden deneme ve kurtarma" bölümü ve `retry` uç satırı)
  - `bridge/roles/gelistirici.md`, `bridge/roles/mimar-gorev.md` (**yalnız Görev 2; Y-013 `main`'de geçerliyse.** Y-013 yoksa Görev 2 atlanır ve rapora yazılır)
  - `mobile/lib/presentation/team/**` (`team_providers.dart` hariç), `mobile/lib/domain/team/usage_summary.dart`
  - `mobile/lib/l10n/app_tr.arb` ve üretilen `app_localizations*.dart`
  - `mobile/test/**` (golden görüntüleri dahil; yalnız değişmesi beklenenler)
  - rapor dosyası
- **Dokunulmaz:** `GitCliClient.cs`, `ClaudeCliRunner.cs`, `ProcessCommandRunner.cs`, `ChildProcessJob.cs`, `ChildEnvironment.cs`, `StageProfile` ve araç izin listeleri, `Migrations.cs` ve şema, `bridge/templates/**`, öteki rol dosyaları, `bridge/AGENTS.md`, `mobile/lib/data/db/**`, `mobile/pubspec.*`, `mobile/lib/presentation/today/**`, `docs/` (rapor dışında). Ajanın araç ya da komut izni genişletilmez. İzinli listenin dışına çıkmak gerekirse dur: raporu "takıldı" yap, issue'ya `[Uygulayan] CHALLENGE` yaz.
- Köprü bu pakette çalıştırılmaz (yalnız `dotnet test`); gerçek koşu S5'in tekrarıdır ve kurucunundur.

## Review Focus

1. **K2:** "değişiklik yok" yolunda klasör geliştirme dalında kalır; ardından `retry` temiz ağaç denetimini geçer. Gerçek git ile testlenir. Test: Görev 1.
2. **K1:** rol metni dosya silmeyi istemez ve geliştiriciye silemeyeceğini, yerine ne yapacağını söyler; araç izinleri aynı. Test: Görev 2 (rol dosyası testleri).
3. **K3:** takılı projede yol haritasına gidilir; "İstek ekle" ve "Çıkar" çalışır; durdurulmuş projede eskisi gibi yok. Test: Görev 3.
4. **Kapsam:** fark yalnız izinli dosyalarda; araç izin listeleri, `GitCliClient.cs`, şema değişmemiş. Test: `git diff --stat origin/main...HEAD`.

---

### Task 1: K2, "değişiklik yok" yolunda dalda kal (köprü)

**Kök neden:** `JobWorker.cs` `CompleteAsync`, `Stage.Develop`: `CommitAllAsync` `false` dönünce `git.CheckoutAsync(workDir, MainBranch, None)` çağrılıyor (bugün satır 308), sonra iş `FailureMessages.NoChanges` ile düşüyor. Dalda eklenmiş `.gitignore` dosyalarının yok saydığı üretilmiş dosyalar `main`'de izlenmeyen olarak kalıyor; sonraki `retry` "commit edilmemiş değişiklik" ile engelleniyor. Aynı dosyadaki `SaveWipAsync` yorumu ve README bunun tersini (dalda kalınır) söylüyor; bu yol atlanmış. S5'te düzeltme koşusunda (`verifyFix`; dalda önceki commit'ler varken) görüldü.

- "Değişiklik yok" yolunda `main`'e dönülmez; klasör geliştirme dalında kalır. Hata iletisi aynı.
- Aynı dosyada `main`'e dönen öteki yolları oku (köprü yeniden başlayınca yarıda kalan `develop` işinin kurtarılması; README "klasör `main`'e döner" diyor). Aynı kusuru taşıyan bir yol varsa **düzeltme**; testle kanıtla ve rapora "Ertelenen bulgular"a yaz (kurtarma yolu ayrı karar ister).
- README: "Yeniden deneme ve kurtarma" bölümüne bu yol eklenir; `retry` için birbiriyle çelişen iki cümle (`201` + hemen düşer / `409`) koddaki gerçek davranışa göre tek cümleye iner. Davranışı koddan ve testten doğrula, tahminle yazma.

- [ ] **Step 1: Başarısız test (gerçek git):** dalda `.gitignore` ekleyen bir ilk geliştirme commit'i ve yok sayılan bir üretilmiş dosya varken, ajanın hiçbir şey değiştirmediği bir düzeltme koşusu iş'i `NoChanges` ile düşürür; ardından `git status --porcelain` boştur, geçerli dal geliştirme dalıdır ve `retry` yeni işi açar (kirli ağaç iletisi yok). Bugün kırmızı olmalı.
- [ ] **Step 2:** Kırmızıyı gör. **Step 3:** Yaz. **Step 4:** Yeşil (üç denetim; `dotnet test` toplamını rapora yaz).
- [ ] **Step 5:** Commit `fix(bridge): stay on the feature branch when the developer changes nothing`, rapor, push.

### Task 2: K1, rol metni dosya silmeyi istemesin (köprü rolleri; Y-013 şart)

**Kök neden:** mimarın görev tanımı "`flutter create` ile gelen sayaç örneği ve onun testi kalmaz" gibi bir kabul ölçütü yazabiliyor. Geliştiricinin araçları (Read, Glob, Grep, Edit, Write; Bash yalnız `flutter`, `dart`) dosya silemez. Örnek test (`test/widget_test.dart`) artık olmayan `MyApp`'i çağırdığı için `flutter analyze` düşüyor; düzeltme koşusunda geliştirici "dosya silemiyorum" deyip hiçbir şey değiştirmiyor. Bu, #8 madde 1'dir.

- `bridge/roles/gelistirici.md`: (a) "Çalışma biçimi" 1. maddeye: iskeleti kurduktan sonra şablonun örnek kodunu ve örnek testini kendi uygulamanınkiyle **değiştir** (üzerine yaz); eski sınıfa başvuran test bırakma. (b) "Sınırlar"a: dosya silemezsin; gereksiz kalan dosyanın içeriğini geçerli ve derlenen bir içerikle değiştir; görev tanımı silme istiyorsa bunu yap ve "Açık kalan"a yaz. Mevcut "Testi kapatmaz, atlamaz, silmezsin" kuralı durur; örnek testin yerine gerçek bir test yazmak bu kuralı çiğnemez (bunu açıkça söyle).
- `bridge/roles/mimar-gorev.md`: "Kabul ölçütleri"ne: ölçüt dosya silmeyi ya da taşımayı isteyemez (geliştirici silemez); "örnek kalmaz" yerine "örnek ekranın ve testinin yerini … alır" biçiminde yaz.
- Metin kısa kalır (her dosyada en çok dört yeni satır). Araç izinleri, `StageProfile` ve öteki roller değişmez.

- [ ] **Step 1:** Rol dosyalarını sınayan mevcut testleri bul (`bridge/tests/**` içinde rol içeriği ya da yükleme testi). Varsa yeni kuralların varlığını sınayan başarısız test ekle; yoksa rol dosyalarının yüklenip boş olmadığını sınayan mevcut düzeni bozmadığını doğrula ve rapora "içerik testi yok" yaz.
- [ ] **Step 2:** Yaz. **Step 3:** Üç denetim yeşil.
- [ ] **Step 4:** Commit `fix(bridge): role text no longer asks the developer to delete files`, rapor, push.

### Task 3: K3, takılı projede yol haritası (mobil)

**Kök neden:** `project_detail_screen.dart` `_content`: yol haritası kartı yalnız `gate == null && !failed && !finished && showsRoadmapCard(project)` iken çiziliyor (bugün satır 400). Proje `failed` olunca kart ve "Tümü" kalkıyor; D13'e, dolayısıyla "İstek ekle" ve "Çıkar"a ulaşılamıyor. Köprü takılı projede ikisine de izin verir.

- Takılı projede, yol haritası varsa (`roadmap != null` ve görünen madde var) hata kartının altında "Yol haritası" başlığı ve kartı çizilir; "Tümü (n)" D13'ü açar. Fikir metni kuralı (R12: kart çizilirken fikir gizlenir) burada da geçerlidir.
- Karar bekleyen (kapı) ve bitmiş (durdurulmuş, birleşmiş) projelerde davranış değişmez. Birleşmiş projede D13'e nasıl gidildiğini kontrol et: bugün yol yoksa (istek zinciri yeniden başlatabildiği halde) aynı kartı orada da çiz ve rapora yaz; durdurulmuş projede çizme.
- D13'te takılan madde "takıldı" etiketiyle görünür (S1'de var); `canRequest` zaten takılı projeye izin veriyor, değiştirme.
- **M2:** Harcama "İşe göre"de proje takılıyken etkin madde "sürüyor" yerine "takıldı" yazar (`usage_summary.dart` ve ekran; gerekirse yeni ARB metni).
- **M1:** "Şu an" kartında bir dakikadan kısa süre "1 dk" yerine "1 dk'dan az" yazar (yeni ARB metni; `durationText` başka yerlerde de kullanılıyor, etkisini testlerden gör; D17'deki sıfır süre kuralı durur).

- [ ] **Step 1: Başarısız testler:** takılı ve yol haritalı projede kart ve "Tümü" görünür, D13 açılır, "İstek ekle" ve bekleyen işte "Çıkar" istek gönderir; takılı ama yol haritasız (K4) projede kart yok; durdurulmuş projede yok; kapıda eskisi gibi; harcamada takılı iş "takıldı"; 59 saniyede "1 dk'dan az", 60 saniyede "1 dk"; metin ölçeği 2.0 ve 320 dp'de taşma yok.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Değişen ve yeni golden'ları (takılı proje, `D6*.png`) rapora yaz; `D1.png` ve `D1-*.png` değişmemeli.
- [ ] **Step 5:** Commit `fix(mobile): roadmap access on a stuck project`, rapor, push.

### Task 4: Teslim

- [ ] **Step 1:** `git fetch origin`; `origin/main` dalda yoksa merge commit ile al; `--force` ve `rebase` yok. Köprüde üç denetim, mobilde üç denetim yeşil (ayrı ayrı); sonuçları rapora yaz. `flutter build apk --debug` başarılı.
- [ ] **Step 2:** `git diff --stat origin/main...HEAD` rapora; izinli liste dışında dosya yok; `git diff origin/main...HEAD -- bridge/src` yalnız `JobWorker.cs`.
- [ ] **Step 3:** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; PR taslak kalır; issue'ya `[Uygulayan] plan tamam — <SHA>`.

## S6'dan sonra

Kurucu S5'i yeniden koşar (issue #44'teki düzenle); bu kez hedef listenin 11–14. ve 17. satırlarıdır. Açık tasarım sorusu (bu pakette değil): geliştiricinin düzeltemediği durum `failed` yerine karar kapısına mı gelmeli; S5 tekrarından sonra değerlendirilir.
