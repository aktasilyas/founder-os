# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 28 Kasım 2026, ~23:25 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `551b9a9` (PR #60: P-A). Öncesi: PR #61 (`407f36a`; PoC-B plan r3, K-032, daraltılmış Y-015), PR #59 (`6bb03fd`; K-031, Y-016).
- **Yön:** K-030 (sıra F0-2b, ilk adım PoC-B; Codex durdu) ve K-031 (paralel yalın pilot: kritik yol seri kalır, yanında en çok bir sınıf içi paket). K-024, K-027, K-028 geçerli. SPRINT-1 kabul edildi (K-029).
- **Kritik yol: F0-2b PoC-B (#16, taslak PR #57, dal `is/16-f0-2b-poc-b`), r3'e daraltıldı (K-032).** Görev 1 betikleri altı turdan sonra da denetçiden kabul almadı (T2 CHALLENGE, PR #57 yorum 7244741323; mimar ACCEPT'i geri alındı). Yedinci tur açılmadı; kurucu "A: daralt" dedi.
  - Plan r3: `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-r3-h1-dar.md`. Yalnız H1 klon kipi, girişsiz negatif testler, ayrı kontrol sandbox'ı (P9, elle), kanıt elle okunur ve sınıfı mimar verir. Betikler `06cfd2e` ucunda dondurulmuş; betik değişmez. H2, Y0, geçici izin, gerçek giriş ve `claude -p` yok.
  - Kapı: plan r3 `main`'de (PR #61), denetçi `F0-2b/POC-B-R3` T1 **ACCEPT** (PR #61 yorum 7244994075; üç maddelik kontrol listesi bağlayıcı, özeti #16 yorum 7245004006). **Kalan tek şart: kurucunun uygulayıcı oturumunda "başındayım, başla" sözü.** #16 onay bağı r3'e göre güncel (plan blob `11a91da`). Tek gözetimli oturum, tahmini 60–75 dk. En büyük bilinmeyen: `HypervisorPlatform`'un Home baskısında açılması.
  - Sonuç gelince: mimar sınıfları yazar, denetçiden `POC-B-R3-SONUC` ister, kurucuya "Aşama 2'ye geç ya da dur" kartını getirir. Bu plan aday ilan etmez; N2 ve N4 bilerek `[V]`.
  - Uygulayıcı: kurucunun `/fos-is 16` ile başlattığı oturum (Seçenek A). Bildirimi CTO'ya gelmez; kurucu "GitHub'a bak" der.
- **Paralel paket P-A (#58): bitti.** PR #60 birleşti (`551b9a9`). Köprü belge ayrıştırıcıları: çit kuralı `Markdown.Fences`'te; çit içindeki `# Yol haritası` ve "Hüküm:" sayılmaz; giriş cümlesi `mimari.md`'ye girmez; görev tanımında dolu `## Kabul ölçütleri` zorunlu. Mimar ACCEPT, 881/881. Ölçüm (K-031): 26 dk, düzeltme turu 0, çatışma yok, token ölçülmedi. Y-016 bitti. Sıradaki paralel paket seçilmedi; seçilirse aynı kalıp (bir sayfalık plan + tek görevlik yetki, tek PR).
- **P-B (mimarda, yapılmadı):** CI kota ve ücret özeti; F0-3 için "Hazır seçenekler" envanteri. Sonra ticari koşullar özeti (K-030 karar 3).
- **Denetçi:** `PARALLEL-LEAN T1` uzlaşıldı (PR #59 yorum 7244742875). `P-A/PLAN` ACCEPT. `POC-B-BETIK` T2 CHALLENGE (daraltmaya yol açtı); `POC-B-R3` T1 ACCEPT. Sonuç gelince `POC-B-R3-SONUC` istenecek.
- **Telefonda hiç oluşmayanlar (testle kapalı, cihaz kanıtı açık):** kalite eşiği kapısı; düşen geliştirmeden sonra "Yeniden dene".
- **F0-5'e kalan:** "geliştirici anlamlı bir testi boşaltır, iş birleşmemeli" ihlal senaryosu; `Markdown.Section`'ın gevşek çit kuralı (`BlockingFindings` çit içindeki bulguyu sayar; temkinli yön). Açık tasarım sorusu: geliştiricinin düzeltemediği durum `failed` yerine karar kapısına mı gelmeli.
- **Akış:** sınıf içi işte uygulayıcıyı CTO başlatır (K-026, Y-011), yalnız kurucunun kendi iletisiyle başlayan turda; `model` açıkça verilir (yalnız CTO Fable). Köprü, gerçek koşu, cihaz ve `risk:guvenlik` işte kurucu başlatır.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık.
- **Worktree'ler:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD `41956b3`), CTO belge worktree'leri (`cto-pa`, `cto-r3`, `cto-devir` ve eskiler; işleri birleşti), uygulayıcı worktree'leri (`fos-is-16-66b1ba` etkin; #58'inki teslim etti). Ana kopya `main`'de ve temiz. Çalışan süreç yok; köprü kapalı.
- **Son test (mimarın koşusu):** köprü `dotnet test` 881/881 (`41956b3`; `main` köprü ağacıyla aynı). `pocb-test.ps1` 279/0 (`06cfd2e`). Mobil `flutter test` 1160/1160 (SPRINT-1 kabulünden; mobil ağacı değişmedi).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011 (bugün hiçbir işte tutmaz: geçerli sınıf içi uygulama yetkisi yok), Y-015 (PoC-B r3, yalnız Aşama 1).
- **Bekleyen kurucu işleri:**
  - #16 uygulayıcı oturumunda "başındayım, başla" ve tek gözetimli oturum; sonuç #16'ya yazılınca CTO'ya "GitHub'a bak".
  - #58'in kapatılması (`durum:bitti`).
  - #28, #30, #31, #37, #38, #44, #46, #50, #24, #55 ve #18'in kapatılması; `main` için dal koruması; makinede işveren verisi doğrulaması.
  - Biten oturumların arşivlenmesi; eski worktree'lerin, iki Codex klonunun ve sentetik proje klasörlerinin kaldırılması.
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Açık süreç işleri (mimarda):** zamanlanmış görevin çift yanıt düzeltmesi (#6 yorum 7228920270); #8'de kapanan maddelerin notu.
- **Dersler (28 Kasım, PoC-B):**
  - Ölçüm aracı ölçtüğü şeyden büyüdü (4.400 satır, altı tur). Güvenlik ölçümünde bile önce en dar kol ve en az satırla başla; genişletmeyi sonuca göre yap.
  - İnceleme turunda plandan fazlasını isteme: R4'teki "kafes dışı döküm" şartı ve R5'teki dar kabul listesi birer ek tura mal oldu. Yeni şart yazmadan önce "bu şartla her kol geçebilir mi" diye izle.
  - Satır düzeyi doğruyken özet ve kapı katmanını ayrıca izle; "düzeltildi" sözüne değil, karşı örneği yeni uçta yeniden kurmaya bak; testi her uçta kendi kopyanda koş.
  - Kurucunun başlattığı oturumdan bildirim gelmez; hızı kurucunun "GitHub'a bak" demesi belirler. Sınıf içi işi Seçenek B ile başlat.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: #16'da Aşama 1 sonucu var mı bak (varsa ham çıktıyı kendin oku, sınıfları yaz, denetçiden `POC-B-R3-SONUC` iste, kurucuya "Aşama 2'ye geç ya da dur" kartını getir); yoksa P-B'yi yaz (CI kota ve ücret özeti, F0-3 hazır seçenek envanteri; bir sayfa).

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
