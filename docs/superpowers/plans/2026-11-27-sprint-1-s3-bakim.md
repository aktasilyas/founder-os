# SPRINT-1 / S3: B-1 bakım ve A38'in iki küçük kusuru

> **For agentic workers:** Plan görev görev uygulanır; adımlar `- [ ]` ile işaretlenir. Uygulayan: Codex (mimarın hazırladığı bağımsız klonda, "Onay iste" kipinde; Y-010).

**Goal:** Üç küçük bakım işi: (1) iki eski rapordaki tailnet adresi ve kullanıcı klasörü yolu yer tutucuyla değiştirilir (#8 madde 6); (2) proje kurulumunda korumalı yol ve süreç kapsama hatalarının istemciye Türkçe iletiyle döndüğü regresyon testiyle kanıtlanır, gerekirse düzeltilir (#8 madde 3); (3) telefonda Projeler listesi kendiliğinden yenilenir ve belge özetlerinde Markdown ters tırnakları ham görünmez (A38 madde 5 ve 6).

**Architecture:** Üç bağımsız görev, üç ayrı commit, tek dal ve tek PR. Görev 1 yalnız iki belge dosyası; Görev 2 köprünün API katmanı ve testleri; Görev 3 telefonun iki dosyası ve testleri. Güvenlik ve izolasyon koduna, köprünün süreç ve git katmanına dokunulmaz.

**Tech Stack:** Görev 2: `net8.0`, xUnit (mevcut). Görev 3: Flutter (mevcut). Yeni paket yok.

**Spec:** Issue #8 (madde 3 ve 6; yorumlar 7219224233, 7222988987), `docs/superpowers/ACIK-KONULAR.md` A38 (madde 5 ve 6), `docs/flutter/KURALLAR.md`, `bridge/AGENTS.md`.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-27-sprint-1-s3-bakim-rapor.md`; her görevden sonra güncelle, commit et, dala push et, issue'ya tek satır yaz. Rapora, yorumlara ve commit'lere adres, kullanıcı klasörü yolu ve belirteç yazılmaz (`<gizlendi>`).
- **İzinli dosyalar** (yalnız bunlara yazılır):
  - `docs/superpowers/reports/2026-11-25-k3-mobil-kumanda-rapor.md`
  - `docs/superpowers/reports/2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md`
  - `bridge/tests/FounderOs.Bridge.Tests/Api/ProjectEndpointsTests.cs`
  - `bridge/src/FounderOs.Bridge/Api/ProjectEndpoints.cs` (yalnız Görev 2'deki test kırmızı kalırsa)
  - `mobile/lib/presentation/team/projects_screen.dart`
  - `mobile/lib/domain/team/doc_summary.dart`
  - `mobile/test/domain/team/doc_summary_test.dart`
  - yeni `mobile/test/presentation/team/projects_screen_refresh_test.dart`
  - özetin göründüğü golden'lar: `mobile/test/goldens/D1-karar-bekliyor.png`, `D4.png`, `D4-ozetsiz.png`, `D5.png`, `D7.png` (yalnız Görev 3 bu görüntüleri değiştirirse)
  - rapor dosyası
- **Dokunulmaz (sınıf dışı ya da S1'in):** `bridge/src/FounderOs.Bridge/Infrastructure/**`, `Application/**`, `Domain/**`, `bridge/roles/**`, `bridge/templates/**`; `mobile/lib/domain/team/**` (`doc_summary.dart` dışında), `mobile/lib/data/**`, `mobile/lib/presentation/**` (`projects_screen.dart` dışında), `mobile/lib/l10n/**`, `mobile/test/support/**`, `pubspec.*`, `*.csproj`. Yeni metin gerekirse ya da izinli liste dışına çıkmak gerekirse dur: raporu "takıldı" yap, issue'ya `[Uygulayan] CHALLENGE` yaz.
- Köprü çalıştırılmaz; telefon ve cihaz yok. Git geçmişi yeniden yazılmaz; adresler geçmişte kalır (kapsam dışı).
- **Golden çakışması:** S1 de golden'ları değiştirir. İkinci birleşecek dal `origin/main`'i merge commit ile alır ve golden'ları yeniden üretir; `--force` ve `rebase` yok. Mimar incelemesinden önce dalın `origin/main` ile birleşebildiğini denetle.
- Onay gerektiren komutlar (Y-010): `git push`, PR ve yorum oluşturma, paket geri yükleme (`dotnet restore`, `flutter pub get`). Her biri kullanıcının onayıyla.

## Review Focus

1. **Redaksiyon tam:** iki dosyada tailnet adresi ve kullanıcı klasörü yolu kalmadı; başka satır değişmedi (yedek dosya adları ve SHA-1 değerleri yerinde).
2. **Test gerçekten kırmızı olabilir:** Görev 2'deki testler sahte git istemcisiyle hatayı kurulumun içinden üretir; yanıt durum kodunu ve Türkçe iletiyi birlikte doğrular.
3. **Yenileme sızmaz:** Projeler ekranı görünmüyorken zamanlayıcı çalışmaz; ekran kapanınca iptal olur.
4. **Kapsam:** fark yalnız izinli dosyalarda.

---

### Task 1: İki rapordaki adres ve kullanıcı yolu (#8 madde 6)

**Files:** iki rapor dosyası.

- `2026-11-25-k3-mobil-kumanda-rapor.md` satır 74 ve 128: tailnet adresi `<gizlendi>` olur (bağlam korunur, ör. `http://<gizlendi>:5080`). Satır 126: kullanıcı klasörü yolu `<kullanıcı klasörü>` olur (ör. `<kullanıcı klasörü>\founder_os_yedek\...`).
- `2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md` satır 192: aynı biçimde.

- [ ] **Step 1:** Önce iki komutu koş; ikisi de eşleşme vermeli (kırmızı):
  - `git grep -c -E '100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.[0-9]+\.[0-9]+' -- docs/superpowers/reports/2026-11-25-k3-mobil-kumanda-rapor.md docs/superpowers/reports/2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md`
  - `git grep -c -E '[A-Za-z]:.Users.' -- docs/superpowers/reports/2026-11-25-k3-mobil-kumanda-rapor.md docs/superpowers/reports/2026-11-25-m2-mobil-arastirma-dosyasi-rapor.md`
- [ ] **Step 2:** Dört satırı düzelt.
- [ ] **Step 3:** İki komutu yeniden koş: çıktı boş, çıkış kodu 1 (`git grep` çalışma ağacını okur). `git diff --stat` yalnız iki dosya ve dört satır.
- [ ] **Step 4:** Commit `docs: redact address and user path in two reports (#8)`, rapor, push.

### Task 2: Kurulum hatalarının Türkçe yanıtı (#8 madde 3)

**Files:** `bridge/tests/FounderOs.Bridge.Tests/Api/ProjectEndpointsTests.cs`; yalnız gerekirse `bridge/src/FounderOs.Bridge/Api/ProjectEndpoints.cs`.

Bulgu yazıldığında `POST /api/projects` korumalı yol (`ProtectedPathStagedException`) ve süreç kapsama (`ProcessContainmentException`) hatalarını yakalamıyordu. Bugünkü kodda `ProjectScaffolder.CreateAsync` klasör kurulduktan sonraki hatayı `ScaffoldIncompleteException` ile sarıyor; madde kapanmış olabilir. Bu görev bunu kanıtlar.

- [ ] **Step 1:** İki test yaz: kurulum sırasında sahte `IGitClient` (testlerdeki mevcut sahte düzenini kullan) `CommitAllAsync`'te sırayla bu iki istisnayı atar. Beklenen: `500`, gövdede `error` alanı `"Proje klasörü kurulamadı"` ile başlar ve klasörün yarım bırakıldığını söyleyen metni içerir (`ApiMessages.FolderLeftIncomplete`); kayıt oluşmaz; klasör silinmez. Üçüncü test: hata ile kuyrukta iş oluşmaz.
- [ ] **Step 2:** `bridge/` içinde koş. Yeşilse üretim koduna dokunma; rapora "madde 3 bugünkü kodda kapalı, kanıt: testler" yaz. Kırmızıysa `ProjectEndpoints.cs`'te bu iki türü mevcut Türkçe hata yoluna ekle ve yeniden koş. `ProcessContainmentException`'ın yeri (madde 2) değişmez.
- [ ] **Step 3:** `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`; geçen/toplam sayısını rapora yaz (taban 822).
- [ ] **Step 4:** Commit `test(bridge): scaffold failures return a Turkish error (#8)`, rapor, push.

### Task 3: Projeler listesi yenilenir, özetlerde ham Markdown yok (A38 madde 5 ve 6)

**Files:** `mobile/lib/presentation/team/projects_screen.dart`, `mobile/lib/domain/team/doc_summary.dart`; testler `mobile/test/domain/team/doc_summary_test.dart`, yeni `mobile/test/presentation/team/projects_screen_refresh_test.dart`.

- **Madde 5:** Projeler ekranı görünürken liste 15 saniyede bir yeniden okunur; ekrana geri dönüldüğünde (ör. proje ekranında onay verip dönünce) hemen okunur. Ekran görünmüyorken ve kapandığında zamanlayıcı durur. Sağlayıcı tanımları `team_providers.dart`'tadır ve değişmez; yenileme ekranın kendi içinden yapılır.
- **Madde 6:** `doc_summary.dart` özet satırlarından satır içi Markdown temizlenir: ters tırnak (`` `kod` `` → `kod`), kalın ve eğik işaretleri (`**`, `__`, `*`, `_` yalnız kelime sınırında), bağlantı `[metin](url)` → `metin`. Kod bloğu ve tablo satırları mevcut kuralla kalır. Metnin anlamı ve kırpma kuralı değişmez.

- [ ] **Step 1: Başarısız testler:** zamanlayıcı 15 sn'de geçidi bir kez daha çağırır (sahte zamanla); ekran kapanınca çağrı durur; geri dönüşte hemen okur. `doc_summary`: dört işaret türünün her biri, iç içe olmayan karma satır, değişmemesi gereken satır (`snake_case_ad`, `2*3`).
- [ ] **Step 2–3:** Kırmızı, yaz.
- [ ] **Step 4:** `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`. Golden değiştiyse yalnız izinli beş görüntüyü yeniden üret ve rapora yaz; başka golden değiştiyse dur ve yaz.
- [ ] **Step 5:** Commit `fix(mobile): refresh projects list and strip inline markdown (A38)`, rapor, push.

### Task 4: Teslim

- [ ] **Step 1:** `git fetch origin`; `origin/main` dalda yoksa merge commit ile al, gerekirse golden'ları yeniden üret, iki klasörde denetimleri yeniden koş.
- [ ] **Step 2:** `git diff --stat origin/main...HEAD` çıktısını rapora koy; izinli liste dışında dosya yok.
- [ ] **Step 3:** Rapor "Bitti — İlyas'ın kabulünü bekliyor"; PR taslak kalır; issue'ya `[Uygulayan] plan tamam — <SHA>`.
