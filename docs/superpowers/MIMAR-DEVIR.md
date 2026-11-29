# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 29 Kasım 2026, ~18:45 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `31b93b3`. 29 Kasım 17:49'da kurucu üç PR'ı birleştirdi: #66 (K-034; **yürürlükte**), #65 ve #57. **#57 ile `bridge/spike/pocb/**` betikleri `main`'e girdi:** bunlar denetçinin iki kez CHALLENGE verdiği, kabul edilmemiş arşivdir; çalıştırılmaz, örnek alınmaz. Kaldırılmaları (kayıt git geçmişinde kalır) ayrı küçük iş olarak önerildi; karar bekliyor. `YETKILER.md` Y-015 "Biten" satırındaki "PR #57 birleşmedi" ifadesi eskidi; ilk yönetim PR'ında düzeltilir.
- **Yön:** **K-034 (29 Kasım): yetki devri ve hız.** Sınıf içi işler sürekli yetkiyle yürür (Y-017); CTO işi seçer, bir sayfalık planı yazar, oturumları başlatır (Y-011), rutin komutları kendisi ve uygulayan çalıştırır (Y-018), sınıf içi teslimi birleştirir ve kapatır (Y-019; `risk:orta`'da denetçi ACCEPT'i de). Kurucuya yalnız kritik kapılar ve özet gider. K-030, K-024, K-027, K-028 geçerli; K-031'in disiplini sürer, paket sayısı sınırı K-034 ile değişti. SPRINT-1 kabul edildi (K-029).
- **İlk iş grubu (K-034):** P-C, F0-5 negatif testleri (`plans/2026-11-29-pc-f0-5-negatif-testler.md`; `risk:dusuk`, yalnız test, Sonnet 5.5) ve P-D, F0-3 çalışma zamanı dilimi (`plans/2026-11-29-pd-f0-3-calisma-zamani.md`; `risk:orta`, Opus 5.5). Sıra: önce P-C; P-D, P-C birleştikten ve kurucu .NET 10 SDK'yı kurduktan sonra (yönetici ister; makinede yalnız SDK 9.0.308 var). Planlar `main`'e girince issue aç, onay bağını ve "Yetki: Y-017" satırını yaz, `durum:onayli` koy, oturumu başlat. Yanında mimar işi: ticari koşullar özeti (K-030 karar 3).
- **F0-2b PoC-B (#16, taslak PR #57, dal `is/16-f0-2b-poc-b`, uç `4ff57ee`): r4 Aşama 1 ölçümden önce durdu; canlı izolasyon deneyi temiz ortam kararına dek bekler (K-034 madde 5).** Etiket `durum:takildi`. Mimarın borcu: en küçük güvenli sonraki adımı maliyetiyle tek kartta getirmek (yeni betik ve yeni araştırma döngüsü yok). Önce: r3 Aşama 1 kurulum adımında durmuş (#16 yorum 7245424771), kurucu "A: elle, dar r4" demişti (K-033).
  - Plan r4: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-r4-elle.md`. Betik yok (`bridge/spike/pocb/**` arşiv); kurucu komutları elle çalıştırır, biçim `--help`'ten; `sbx` kullanıcı başına kurulur (belgeye göre `DockerSandboxes.msi` yönetici istemez; UAC çıkarsa dur); `shell` ajanı, Claude girişi yok; ön ayar `balanced`.
  - r4 Aşama 1 (28 Kasım ~23:58 – 29 Kasım ~01:15, kurucu başında): kapı tamamdı (PR #64 `32f0522`, denetçi `POC-B-R4` T1 ACCEPT, PR #64 yorum 7245633277). Kurulum kullanıcı başına ve UAC'siz, dört ayar istenen değerde geri okundu (etkin izolasyon doğrulanmadı), iki sandbox kuruldu. Kanal denetiminde iki sandbox'ta `GH_TOKEN` GitHub belirteci biçiminde çıktı (değer okunmadan: önek ve 40 karakter; `sbx secret ls` boş); uygulayan durdu, **negatif ölçüm yapılmadı** (#16 yorum 7246382829). Kurucunun "B: önce karşılaştır" kararı denetçinin `POC-B-R4-DUR` T1 CHALLENGE'ı ile düştü (7246454010; mimar kabul etti, 7246469999); Adım 8 geri alma yapıldı, `sbx` kaldırıldı.
  - Mimarın sınıfları (#16 yorum 7246661844, uç `4ff57ee`; fark yalnız ölçüm belgesi ve rapor, `bridge/spike/pocb/**` değişmedi): kurulum ve ayarlar "gözlendi"; `GH_TOKEN`, bütün negatif testler, K2 ve `default-fs-read/write-allow-all` `[V]`. Kayıt cümlesi (denetçinin düzeltmesiyle; 7248238807, kabul 7248374369): "H1 yönetici istemeden kuruldu; sandbox ve ürün kaldırıldı, kalan izler kayıtlı, tam geri alma doğrulanmadı. GitHub belirteci biçimli değer belgelenmiş yer tutucuyla uyumlu ancak gerçek/efektif yetki doğrulanmadı; negatif ölçüm yapılmadı." **H1 aday değil; Aşama 2 bu sonuçla açılamaz.** Makinede kalan: HypervisorPlatform açık, sentetik `<poc-kök>`, kullanıcı `PATH` sonundaki `;` silindi, r3 defterinde P6 `niyet`.
  - Denetçi `F0-2b/POC-B-R4-SONUC` T1: PARTIAL_ACCEPT (sınıflar doğru), güvenlik BLOCKED (#16 yorum 7248238807); mimar iki başlığı da kabul etti (7248374369), konu kapandı. Kart düzeltildi (7248374369): A′ (H1 bir kez daha, yalnız gerçek sır taşımayan ayrı Windows test kullanıcısında ya da eşdeğerliği kanıtlı temiz ortamda, sentetik kimlikle; yeni plan, yetki kaydı ve denetçi turu ister), B (H1'i bırak, yalın WSL2 kolu), C (F0-2b'yi beklet). Önceki A (yalnız `gh` oturumu kapalı) geçersiz: kullanıcı ortamında üç sır benzeri değişken var ve `sbx` ortamı kimlik için tarıyor (defter 2c, 2d). Karar gelene dek canlı adım yok. **GitHub CLI yetkisinin iptali kayıtta yalnız "önerildi"; yapıldığı teyit edilmedi.** Uygulayıcı: kurucunun oturumu (Seçenek A).
- **Paralel paket P-A (#58): bitti.** PR #60 birleşti (`551b9a9`). Köprü belge ayrıştırıcıları: çit kuralı `Markdown.Fences`'te; çit içindeki `# Yol haritası` ve "Hüküm:" sayılmaz; giriş cümlesi `mimari.md`'ye girmez; görev tanımında dolu `## Kabul ölçütleri` zorunlu. Mimar ACCEPT, 881/881. Ölçüm (K-031): 26 dk, düzeltme turu 0, çatışma yok, token ölçülmedi. Y-016 bitti. Sıradaki paralel paket seçilmedi; seçilirse aynı kalıp (bir sayfalık plan + tek görevlik yetki, tek PR).
- **P-B: `main`'de (PR #63, `bdaed94`)** (`docs/superpowers/specs/2026-11-28-pb-ci-ve-f0-3-hazir-secenekler.md`). CI 0 $ ile açılabilir (Free planda özel depoda dal koruması yok); F0-3 için NuGet kilit dosyası ve NuGetAudit, mobilde osv-scanner, sır taramasında gitleaks. Açık: .NET 8 destek bitişinin teyidi (köprü hâlâ `net8.0`). Sıradaki mimar işi: ticari koşullar özeti (K-030 karar 3).
- **Denetçi:** `PARALLEL-LEAN T1` uzlaşıldı (PR #59 yorum 7244742875). `P-A/PLAN` ACCEPT. `POC-B-BETIK` T2 CHALLENGE (daraltmaya yol açtı); `POC-B-R3` T1 ACCEPT; `POC-B-R4` T1 ACCEPT; `POC-B-R4-DUR` T1 CHALLENGE (geçerli sayıldı). `POC-B-R4-SONUC` T1 PARTIAL_ACCEPT, güvenlik BLOCKED (7248238807; mimar ACCEPT 7248374369); denetçiden bekleyen yanıt yok.
- **Telefonda hiç oluşmayanlar (testle kapalı, cihaz kanıtı açık):** kalite eşiği kapısı; düşen geliştirmeden sonra "Yeniden dene".
- **F0-5'e kalan:** "geliştirici anlamlı bir testi boşaltır, iş birleşmemeli" ihlal senaryosu; `Markdown.Section`'ın gevşek çit kuralı (`BlockingFindings` çit içindeki bulguyu sayar; temkinli yön). Açık tasarım sorusu: geliştiricinin düzeltemediği durum `failed` yerine karar kapısına mı gelmeli.
- **Akış (K-034):** plan PR'ı (bir sayfa; birkaç plan tek PR'da) → `main` (kurucu ya da Y-008 ile denetçi) → CTO issue'yu açar, onay bağını ve "Yetki: Y-017" satırını yazar, `durum:onayli` koyar → CTO oturumu başlatır (Y-011; yalnız kurucunun kendi iletisiyle başlayan turda; `model` açıkça verilir, yalnız CTO Fable) → teslimi CTO inceler, testi kendi kopyasında koşar → Y-019 şartları tutuyorsa birleştirir ve kapatır. Köprü, gerçek koşu, cihaz ve `risk:guvenlik` işte kurucu başlatır.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık.
- **Worktree'ler:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD `41956b3`), CTO belge worktree'leri (`cto-pa`, `cto-r3`, `cto-devir` ve eskiler; işleri birleşti), uygulayıcı worktree'leri (`fos-is-16-66b1ba` etkin; #58'inki teslim etti). Ana kopya `main`'de ve temiz. Çalışan süreç yok; köprü kapalı.
- **Son test (mimarın koşusu):** köprü `dotnet test` 881/881 (`41956b3`; `main` köprü ağacıyla aynı). `pocb-test.ps1` 279/0 (`06cfd2e`). Mobil `flutter test` 1160/1160 (SPRINT-1 kabulünden; mobil ağacı değişmedi).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017 (sınıf içi uygulama), Y-018 (rutin komutlar), Y-019 (sınıf içi birleştirme ve kapatma). Y-015 kapandı. Gözden geçirme: 13 Aralık 2026.
- **Bekleyen kurucu işleri:**
  - .NET 10 SDK kurulumu (P-D'nin ön koşulu; yönetici ister): `winget install --id Microsoft.DotNet.SDK.10 --exact --source winget`.
  - GitHub CLI OAuth yetkisinin iptali ve güvenlik günlüğüne bakılması (#16 yorum 7246469999 sıra 2); yapıldıysa #16'ya tek satır. Değer istenmez.
  - F0-2b için temiz ortam kararı (mimarın kartı gelince).
  - `main` için dal koruması; makinede işveren verisi doğrulaması; biten oturumların arşivlenmesi; iki Codex klonunun ve sentetik proje klasörlerinin kaldırılması.
- **K-034 birleşince CTO'ya geçen işler (Y-019, Y-018):** #58'in ve kabulü kayıtlı SPRINT-1 issue'larının kapatılması (#28, #30, #31, #37, #38, #44, #46, #50; her birinde PR'ın birleştiğini ve kabul kaydını denetle). #24, #55 ve #18 karar ya da pilot issue'larıdır; kapatmadan önce kaydına bak. Birleşmiş işlerin worktree'lerinin kaldırılması (zorlamasız).
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Açık süreç işleri (mimarda):** zamanlanmış görevin çift yanıt düzeltmesi (#6 yorum 7228920270); #8'de kapanan maddelerin notu.
- **Dersler (28 Kasım, PoC-B):**
  - Ölçüm aracı ölçtüğü şeyden büyüdü (4.400 satır, altı tur). Güvenlik ölçümünde bile önce en dar kol ve en az satırla başla; genişletmeyi sonuca göre yap.
  - İnceleme turunda plandan fazlasını isteme: R4'teki "kafes dışı döküm" şartı ve R5'teki dar kabul listesi birer ek tura mal oldu. Yeni şart yazmadan önce "bu şartla her kol geçebilir mi" diye izle.
  - Satır düzeyi doğruyken özet ve kapı katmanını ayrıca izle; "düzeltildi" sözüne değil, karşı örneği yeni uçta yeniden kurmaya bak; testi her uçta kendi kopyanda koş.
  - Kurucunun başlattığı oturumdan bildirim gelmez; hızı kurucunun "GitHub'a bak" demesi belirler. Sınıf içi işi Seçenek B ile başlat.
  - Canlı adımdan önce her dış varsayım için salt okunur ön yoklama yap (paket bildirimi, resmi belge). r3 tek bir `winget show` ile görülebilecek kurulum kapsamında kırıldı; ilk okumada "makine kapsamı" diye yanlış da yorumlandı (bildirim etiketi öyle, yükleyici kullanıcı başına).
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: plan PR'ı (P-C, P-D) birleşti mi bak. Birleştiyse P-C issue'sunu aç ve oturumu başlat (Y-011, kurucunun iletisiyle başlayan turda); teslimi incele, testi kendi kopyanda koş, Y-019 ile birleştir. Ardından `dotnet --list-sdks` 10.0.x gösteriyorsa P-D. Birleşmediyse ticari koşullar özeti.

## Rol

Founder OS'un CTO'su ve baş mimarısın. Rolün tanımı, sorumlulukların ve sınırların tek yerde durur: `.claude/skills/fos-cto/SKILL.md`. Bu dosya yalnız değişken durumu ve depoya özgü pratik notları taşır.

## Çalışma döngüsü

Protokol: `docs/superpowers/specs/2026-11-26-ai-ekip-is-akisi-design.md`.

1. Plan `docs/superpowers/plans/` altına yazılır ve bir issue açılır (şablon: `.github/ISSUE_TEMPLATE/is.md`). Bağımsız inceleme issue ya da PR altında, en çok iki tur.
2. Kurucu onaylar; karar `KARARLAR.md`, yetki `YETKILER.md` içine kaynağıyla yazılır; issue `durum:onayli` olur ve onay bağı (plan blob SHA, commit, taban SHA, kapsam) gövdeye yazılır.
3. Kurucu Code'a `/fos-is <no>` yazar. Code işin dalında uygular, her görevden sonra raporu günceller, push eder ve issue'ya tek satır yazar.
4. Mimar issue, rapor (`docs/superpowers/reports/<plan>-rapor.md`), commit ve PR farkını inceler; bulguyu issue'ya yazar; Code oturumunun sürmesine, sıkıştırılmasına ya da yenilenmesine karar verir. Kalıcı açık konular `ACIK-KONULAR.md` içine; bu dosyayı yalnız mimar değiştirir.
5. PR'ı kurucu birleştirir.

## Repo ve git

- `aktasilyas/founder-os`. `main`'e doğrudan push yok; her iş bir dal ve PR. Commit: `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`; push: `git -c push.negotiate=true push -u origin <dal>`. Commit mesajının sonunda oturumun verdiği atıf satırları.
- Oturumda GitHub GraphQL kapalı; issue, etiket ve PR işlemleri `gh api repos/aktasilyas/founder-os/...` (REST) ile yapılır.
- Depo erişimi her oturumda denenir (`add_repo`); yazma erişimi kurucunun o oturumdaki sözüne bağlıdır. Depo, masaüstü uygulamasında klasör bağlanınca kurucunun bilgisayarından da okunabilir; o yoldan commit atılmaz.
- Web uygulaması (Next.js, `src/`) donduruldu (24 Kasım); kuralları Dart taşımasının referansı. Flutter: `docs/flutter/KAPSAM.md`, `KURALLAR.md`, `TASARIM.md`; kod `mobile/`. Köprü: `bridge/`, kuralları `bridge/AGENTS.md`.

## Figma

Dosya "Founder OS — Mobil", fileKey `mKBkVjVj1L3Snc8WACw0YW`, sayfa `Mobil v1`. Renk değişkenleri koleksiyonu `Renk`. Çerçeveler: A1 3:82, A2 5:64, A3 9:236, A4 5:239, A5 9:309, A6 9:377, A7 5:158, A8 12:224, A9 12:424, A10 12:481; B1 13:250, B2 13:315, B3 13:427, B4 13:496, B5 15:445, B6 14:315, B7 14:451, B8 14:504; C1 14:546, C2 15:529, C3 14:612; Bileşenler 3:24, Temeller 15:612. İlyas'ın koltuğu Collab olduğu için bağlantı ayda 20 çağrıyla sınırlı (A17); çerçevelerin PNG'leri `docs/flutter/ekranlar/` altında, önce onlara bak. Örnek metinlerde "fi" arasına U+200C konur (yalnız Figma'da).
