# SPRINT-1 / S7: kapanış düzeltmeleri (K4, K5)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** S5 ikinci koşusunda (T2) görülen iki kusur kapanır: mimarın görev tanımı baştaki bir giriş cümlesi yüzünden düşmez (K4); düzeltme işi telefonda köprünün koşturacağı sırada görünür (K5). Yeni kapsam yok.

**Kaynak:** T2 raporu `docs/superpowers/reports/2026-11-28-sprint-1-s5-kabul-kosusu-rapor.md` "Koşu T2" (PR #49), issue #44; denetçinin `S5/T2-DENETCI` (#44 yorum 7237826434) ve `S6/ROL-T1` (#48 yorum 7237826924) yanıtları. Kök nedenler mimar tarafından kodda doğrulandı.

**Tech Stack:** .NET 8 (köprü), Flutter (mobil). Yeni paket yok. API ve şema değişmez.

## Hazır seçenekler (K-028)

Yeni yetenek yok; kabul edilmiş kodda iki kusur. K4 için karşılaştırılan yollar:

| Yol | Değerlendirme |
|---|---|
| Rol metnine "ilk satır başlık olsun" yazmak | Zaten yazılı (`mimar-gorev.md` son satırı) ve bir kez uyulmadı; tek başına kanıt değil |
| Biçim hatasında aşamayı kendiliğinden bir kez yeniden koşmak | Kota harcar (~100 bin token), kendiliğinden yineleme kuralımıza aykırı; seçilmedi |
| **Belirlenimli belge sınırı (seçilen)** | Çıktıda kod çiti dışında, satır başında `# Görev: ` ile başlayan **tek** satır varsa belge o satırdan başlar; öncesi atılır. Sıfır ya da birden çok başlık, çit içindeki başlık, başlıktan sonra boş belge: eskisi gibi reddedilir. Kapıyı gevşetmez: belgenin kendisi aynı denetimlerden geçer |

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-28-sprint-1-s7-kapanis-duzeltmeleri-rapor.md`; her görevden sonra güncelle, commit et, dala push et (`git push -u origin <dal>`; uzak ucu `git ls-remote` ile doğrula), issue'ya tek satır yaz. Rapora adres, kullanıcı yolu ve belirteç yazılmaz.
- Köprü görevi `bridge/` içinde: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`. Mobil görev `mobile/` içinde: `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`. İki test koşusu aynı anda başlatılmaz.
- **İzinli dosyalar** (yalnız bunlara yazılır):
  - `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (yalnız `Stage.Spec` çıktısının sınırı; gerekirse aynı klasörde küçük, saf bir yardımcı sınıf)
  - `bridge/tests/FounderOs.Bridge.Tests/**`
  - `bridge/README.md` (yalnız görev tanımı biçimini anlatan satır, varsa)
  - `bridge/roles/gelistirici.md` (**yalnız Görev 3; Y-014 `main`'de geçerliyse.** Yoksa Görev 3 atlanır ve rapora yazılır)
  - `mobile/lib/domain/team/**`, `mobile/lib/presentation/team/**` (`team_providers.dart` hariç)
  - `mobile/lib/l10n/app_tr.arb` ve üretilen `app_localizations*.dart` (yalnız gerekirse)
  - `mobile/test/**` (golden'lar dahil; yalnız değişmesi beklenenler)
  - rapor dosyası
- **Dokunulmaz:** `GitCliClient.cs`, `ClaudeCliRunner.cs`, `ProcessCommandRunner.cs`, `ChildProcessJob.cs`, `StageProfile` ve araç izin listeleri, `QualityGate`, `Verifier`, plan ve inceleme çıktılarının ayrıştırıcıları, şema, `bridge/templates/**`, öteki rol dosyaları, `mobile/lib/data/**`, `mobile/pubspec.*`, `mobile/lib/presentation/today/**`, `docs/` (rapor dışında). API ya da şema değişikliği gerekiyorsa dur: raporu "takıldı" yap, issue'ya `[Uygulayan] CHALLENGE` yaz.
- Köprü bu pakette çalıştırılmaz (yalnız `dotnet test`).

## Review Focus

1. **K4 fail-closed kalır:** yalnız "tek, çit dışı, satır başı başlık" durumu kabul edilir; her belirsiz durum reddedilir. Negatif testlerin tamamı var. Test: Görev 1.
2. **K5 sıra köprüyle aynı:** telefondaki sıra `Features.NextPending` kuralını yansıtır (bekleyenlerde önce düzeltmeler, sonra ötekiler; ikisi de `seq` artan); `seq` değişmez, rozet numarası aynı kalır. İki ekranda (D13 ve proje kartı) aynı işlev kullanılır. Test: Görev 2.
3. **Kapsam:** fark yalnız izinli dosyalarda; `bridge/src` farkı yalnız `Application/` altında; API, şema, izinler değişmemiş. Test: `git diff --stat origin/main...HEAD`.

---

### Task 1: K4, görev tanımının belge sınırı (köprü)

**Kök neden:** `JobWorker.cs` `CompleteAsync`, `Stage.Spec`: çıktı yalnız baştaki boşluk ve BOM'dan kırpılıyor, sonra `StartsWith("# Görev")` ile denetleniyor (bugün satır 346–351). T2'de mimarın iletisi "Gerekli dosyaları okudum; görev tanımı aşağıda." cümlesiyle başladı; ardından biçimi doğru bir belge geliyordu; iş "Görev tanımı beklenen biçimde değil." ile düştü.

- Kural (Hazır seçenekler tablosundaki seçilen yol): çıktıda kod çiti (` ``` ` ya da `~~~`) dışında, satır başında `# Görev: ` ile başlayan satırlar sayılır. Tam olarak bir tane varsa belge o satırdan çıktının sonuna kadardır ve `gorev.md`'ye yalnız bu yazılır. Sıfır ya da birden çok ise iş bugünkü iletiyle düşer.
- Başlık satırında addan sonra metin olmalı (`# Görev: ` tek başına reddedilir). Başlıktan sonra en az `## Kabul ölçütleri` başlığı bulunmalı; yoksa reddedilir. (Bugün bu denetim yoksa ekleme kapıyı sıkılaştırır; eklerken mevcut testleri kırıyorsa dur ve rapora yaz, denetimi ekleme.)
- Atılan ön metin kaybolmaz: iş kaydındaki `result` mimarın bütün iletisi olarak kalır (bugünkü gibi); yalnız dosyaya yazılan belge kırpılır.
- Plan aşamasının (`Stage.Plan`) ve incelemenin ayrıştırıcılarına dokunma. Onlarda aynı kırılganlık varsa testle göster ve rapora "Ertelenen bulgular"a yaz.

- [ ] **Step 1: Başarısız testler:** (a) baştaki tek cümleli giriş + geçerli belge → kabul, `gorev.md` başlıkla başlar; (b) birkaç paragraf giriş → kabul; (c) başlık yok → ret; (d) iki başlık → ret; (e) başlık yalnız kod çiti içinde → ret; (f) çit içinde bir başlık ve dışında bir başlık → dıştaki alınır; (g) satır ortasında `# Görev:` → ret; (h) `# Görev: ` boş adla → ret; (i) `## Kabul ölçütleri` yok → ret; (j) bugün geçen biçim (ilk satır başlık, BOM'lu ve boşluklu) → eskisi gibi kabul; (k) belgeden sonra gelen kapanış cümlesi belgede kalır (bugünkü davranış; değiştirme).
- [ ] **Step 2:** Kırmızıyı gör. **Step 3:** Yaz. **Step 4:** Yeşil (üç denetim; `dotnet test` toplamını rapora yaz).
- [ ] **Step 5:** Commit `fix(bridge): accept a task document after a short preamble`, rapor, push.

### Task 2: K5, yol haritasında yürütme sırası (mobil)

**Kök neden:** telefon maddeleri `seq` sırasıyla çiziyor. Köprü bekleyen düzeltmeyi öteki bekleyenlerden önce koşturur (`bridge/src/FounderOs.Bridge/Domain/Feature.cs` `Features.NextPending`: önce `fix`'ler `seq` artan, sonra ötekiler `seq` artan). T2'de düzeltme (6) isteğin (5) altında göründü; "yol haritasının başına girer" cümlesiyle çelişti.

- `lib/domain/team` içinde tek bir saf işlev görünen maddeleri gösterim sırasına dizer: önce bekleyen olmayanlar (birleşmiş, süren, takılı, karar bekleyen) `seq` artan; sonra bekleyenler köprünün kuralıyla (önce `fix`, sonra ötekiler; ikisi de `seq` artan). Çıkarılanlar listede yok (bugünkü gibi).
- D13 ve proje ekranındaki yol haritası kartı (D12 penceresi dahil) bu işlevi kullanır. Rozet numarası `seq` olarak kalır; numaralar sırasız görünebilir, bu beklenen davranıştır.
- İlerleme çubuğunun parça sayısı ve "İş n/m" hesabı değişmez; değişmesi gerekiyorsa dur ve rapora yaz.
- **M7:** D13 başlığındaki sayımda takılı madde "sürüyor"a sayılmaz; `"<n> iş · <a> birleşti, <b> sürüyor, <c> sırada"` biçimi korunur, takılı varsa sona `", <d> takıldı"` eklenir (yeni ARB metni ya da mevcut çoğul biçiminin genişletilmesi).

- [ ] **Step 1: Başarısız testler:** sıralama tablosu (yalnız özellikler; bekleyen düzeltme + bekleyen istek; iki düzeltme; süren düzeltme; çıkarılmış madde; T2'deki dizilim: 1–3 birleşmiş, 5 istek, 6 düzeltme → 1, 2, 3, 6, 5); D13 ve kart aynı sırayı gösterir; D12 penceresi süren maddeyi ortada tutar; başlıkta takılı sayımı; metin ölçeği 2.0.
- [ ] **Step 2–4:** Kırmızı, yaz, yeşil. Değişen golden'ları rapora yaz; `D1.png` ve `D1-*.png` değişmemeli.
- [ ] **Step 5:** Commit `fix(mobile): roadmap shows the execution order`, rapor, push.

### Task 3: Rol metninde "üzerine yaz" kuralının daraltılması (Y-014 şart)

**Kaynak:** denetçinin `S6/ROL-T1` bulgusu. S6'da eklenen "Gereksiz kalan bir dosyanın içeriğini geçerli ve derlenen bir içerikle değiştir" cümlesi örnek testle sınırlı değil; yanlış yönlenen bir ajan anlamlı bir testi boşaltmayı buna dayandırabilir. İnceleyici rolü zaten "kapatılmış ya da boş bırakılmış test" ve "bir şey sınamayan test" arıyor; bu görev yalnız geliştirici metnini daraltır.

- `bridge/roles/gelistirici.md`, "Sınırlar": mevcut cümle şu anlamı taşıyacak biçimde yeniden yazılır (en çok iki satır): üzerine yazma yalnız şablonun örnek dosyaları ve görev tanımının adını verdiği dosyalar içindir; mevcut bir testi boşaltamaz, doğrulamalarını kaldıramaz ya da işlevsiz bırakamazsın.
- Başka rol dosyası, araç izni, `QualityGate` ve `Verifier` değişmez. Gerçek ihlal senaryosu (testi boşaltan geliştirme) F0-5'in işidir; bu pakette kalite motoru yazılmaz.

- [ ] **Step 1:** Yaz. **Step 2:** Köprüde üç denetim yeşil.
- [ ] **Step 3:** Commit `fix(bridge): narrow the overwrite rule in the developer role`, rapor, push.

### Task 4: Teslim

- [ ] **Step 1:** `git fetch origin`; `origin/main` dalda yoksa merge commit ile al; `--force` ve `rebase` yok. Köprüde ve mobilde üçer denetim yeşil (ayrı ayrı); sonuçları rapora yaz. `flutter build apk --debug` başarılı.
- [ ] **Step 2:** `git diff --stat origin/main...HEAD` rapora; izinli liste dışında dosya yok.
- [ ] **Step 3:** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; PR taslak kalır; issue'ya `[Uygulayan] plan tamam — <SHA>`.

## S7'den sonra

Telefonda kısa doğrulama (tam zincir değil): bir projede plan onayından sonra "Düzeltme iste" ve "İstek ekle" ile sıranın doğru göründüğüne bakmak. K4 yalnız mimar giriş cümlesi yazarsa görülür; kanıtı testlerdir. Kalite eşiği kapısı (17. satır) ve düşen geliştirmeden sonra "Yeniden dene" (K2) telefonda hiç oluşmadı; ikisi de testle kapalı, cihaz kanıtı açık not olarak kalır.
