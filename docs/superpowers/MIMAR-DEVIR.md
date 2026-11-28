# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 28 Kasım 2026, ~22:50 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `09d2bf0` (PR #56: K-030, PoC-B planı r2, Y-015). Bu blok P-A planını, K-031'i ve Y-016'yı taşıyan PR ile gelir.
- **Yön:** K-030 (sıra F0-2b, ilk adım PoC-B; Codex durdu) ve K-031 (paralel yalın pilot: kritik yol seri kalır, yanında en çok bir sınıf içi paket). K-024, K-027, K-028 geçerli. SPRINT-1 kabul edildi (K-029).
- **Kritik yol: F0-2b PoC-B (#16, taslak PR #57, dal `is/16-f0-2b-poc-b`).** Görev 1 (betikler ve kuru deneme) altı düzeltme turundan geçti. Uç `06cfd2e`: **mimar ACCEPT** (#16 yorum 7244655437); `pocb-test.ps1` mimarın kopyasında 279 tamam, 0 hata. Denetçiden `F0-2b/POC-B-BETIK` **T2 istendi** (PR #57 yorum 7244655716; son tarih 29 Kasım 12:00). Canlı adım yok, makinede kurulum yok.
  - Kapı (üçü birden): mimar ACCEPT (var), denetçi T2 ACCEPT (bekleniyor), kurucunun oturumda "başındayım, başla" sözü. Uç değişirse iki kabul de düşer. Canlı oturumda betik değişmez (`-KabulUcu`).
  - **T2 ACCEPT değilse yeni betik turu açılmaz** (kurucuya ve denetçiye söz): kurucuya tek karar götürülür, PoC-B yalnız H1 koluyla ve kesin dur satırlarıyla sürsün (plan değişikliği).
  - Canlıda sonuç `B-bekliyor` çıkarsa oturum durur, redakte çıktıyı #16'ya yazar; B kararını mimar verir, o grubun her satırını ve döküm (H1'de Y0 eşi) karşılığını tek tek yazarak. Yorum numarası `-BKarari` ile kayda girer.
  - Bilerek açık (canlıda bakılacak, yanlış geçme üretmez): `socat -T` yarışı, ham ICMP alıcısı ve bağlantı yerel IPv6 bağlama, `sbx` ve `srt` sözdizimi, `localhost:<port>` kural biçimi. En büyük bilinmeyen hâlâ `HypervisorPlatform`'un Home baskısında açılması.
  - Uygulayıcı: kurucunun `/fos-is 16` ile başlattığı oturum (Seçenek A, Opus 5.5), Görev 1 kapısında duruyor. Bildirimi CTO'ya gelmez; kurucu "GitHub'a bak" der.
- **Paralel paket P-A (#58):** köprü belge ayrıştırıcıları (çit içindeki `# Yol haritası` ve "Hüküm:", giriş cümlesi, `## Kabul ölçütleri` zorunluluğu). Plan `docs/superpowers/plans/2026-11-28-pa-ayristirici-saglamligi.md`. Bu PR birleşince: mimar #58'e onay bağını yazar, `durum:onayli` yapar ve kurucunun iletisiyle başlayan turda oturumu başlatır (Seçenek B, Y-011; `model` Sonnet 5.5). Tavan: bir teslim, bir düzeltme turu. Ölçüm: süre, tur sayısı, kurucu dakikası; kıyas S6 ve S7.
- **P-B (mimarda, yapılmadı):** CI kota ve ücret özeti; F0-3 için "Hazır seçenekler" envanteri. Sonra ticari koşullar özeti (K-030 karar 3).
- **Denetçi:** `KOORD-1 / PARALLEL-LEAN T1` (#6 yorum 7244562779) yanıtlandı: ADAPT (7244583225); denetçinin dönüşü bekleniyor. `POC-B-BETIK` T1 CHALLENGE idi (dört başlık; R3–R6 ile ele alındı).
- **Telefonda hiç oluşmayanlar (testle kapalı, cihaz kanıtı açık):** kalite eşiği kapısı; düşen geliştirmeden sonra "Yeniden dene".
- **F0-5'e kalan:** "geliştirici anlamlı bir testi boşaltır, iş birleşmemeli" ihlal senaryosu. Açık tasarım sorusu: geliştiricinin düzeltemediği durum `failed` yerine karar kapısına mı gelmeli. Ayrıştırıcı girdileri P-A'ya alındı.
- **Akış:** sınıf içi işte uygulayıcıyı CTO başlatır (K-026, Y-011), yalnız kurucunun kendi iletisiyle başlayan turda; `model` açıkça verilir (yalnız CTO Fable). Köprü, gerçek koşu, cihaz ve `risk:guvenlik` işte kurucu başlatır.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık.
- **Worktree'ler:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD `06cfd2e`), `cto-pa` (bu PR'ın dalı), eski CTO belge worktree'leri (işleri birleşti), uygulayıcı worktree'leri (`fos-is-16-66b1ba` etkin; ötekiler teslim etti). Ana kopya `main`'de ve temiz. Çalışan süreç yok; köprü kapalı.
- **Son test (mimarın koşusu):** `pocb-test.ps1` 279/0 (`06cfd2e`). Köprü `dotnet test` 856/856 ve mobil `flutter test` 1160/1160 (SPRINT-1 kabulünden; ürün kodu o günden beri değişmedi).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-015 (PoC-B), Y-016 (P-A; bu PR birleşince).
- **Bekleyen kurucu işleri:**
  - Bu PR'ın birleştirilmesi (P-A'nın onayı).
  - T2 ACCEPT gelince #16 oturumuna "başındayım, başla" ve iki gözetimli oturum (her biri tahmini 60–75 dk).
  - #28, #30, #31, #37, #38, #44, #46, #50, #24, #55 ve #18'in kapatılması; `main` için dal koruması; makinede işveren verisi doğrulaması.
  - Biten oturumların arşivlenmesi; eski worktree'lerin, iki Codex klonunun ve sentetik proje klasörlerinin kaldırılması.
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Açık süreç işleri (mimarda):** zamanlanmış görevin çift yanıt düzeltmesi (#6 yorum 7228920270); #8'de kapanan maddelerin notu.
- **Dersler (28 Kasım, PoC-B):**
  - Ölçüm aracı ölçtüğü şeyden büyüdü (4.400 satır, altı tur). Güvenlik ölçümünde bile önce en dar kol ve en az satırla başla; genişletmeyi sonuca göre yap.
  - İnceleme turunda plandan fazlasını isteme: R4'teki "kafes dışı döküm" şartı ve R5'teki dar kabul listesi birer ek tura mal oldu. Yeni şart yazmadan önce "bu şartla her kol geçebilir mi" diye izle.
  - Satır düzeyi doğruyken özet ve kapı katmanını ayrıca izle; "düzeltildi" sözüne değil, karşı örneği yeni uçta yeniden kurmaya bak; testi her uçta kendi kopyanda koş.
  - Kurucunun başlattığı oturumdan bildirim gelmez; hızı kurucunun "GitHub'a bak" demesi belirler. Sınıf içi işi Seçenek B ile başlat.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: PR #57'de T2 yanıtına bak (ACCEPT ise kurucuya "başındayım, başla" adımını söyle; değilse daraltma kararını getir); bu PR birleştiyse #58'in onay bağını yaz ve oturumu başlat; P-B'yi yaz.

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
