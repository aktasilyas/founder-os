# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 29 Kasım 2026, ~19:10 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `3736897`. Açık PR: yalnız bu devir PR'ı. Çalışan süreç ve etkin uygulayıcı oturumu yok; köprü kapalı. Ana kopya `main`'de ve temiz.
- **Yön:** K-034 (yetki devri) ve K-035 (gözetimli iş grubu sürdürme) yürürlükte. Sınıf içi (`risk:dusuk`, `risk:orta`) işte CTO planı yazar, oturumu başlatır, teslimi inceler, birleştirir ve kapatır; kurucuya yalnız kritik kapılar gider. K-030, K-024, K-027, K-028 geçerli; K-031'in disiplini sürer.
- **Akış:** plan PR'ı (bir sayfa; birkaç plan tek PR'da) → `main` (Y-008 ile denetçi ya da kurucu) → CTO issue'yu açar (onay bağı, "Yetki: Y-017", `durum:onayli`) → oturum (Y-011; `model` açıkça, yalnız CTO Fable) → CTO farkı okur ve testi kendi kopyasında koşar → `risk:dusuk`: CTO birleştirir (Y-019); `risk:orta`: aynı SHA'da denetçi ACCEPT'i, sonra denetçi (Y-008) ya da CTO. Taslaktan çıkarma: `gh pr ready <no>`. Birleştirme: `gh api -X PUT .../pulls/<no>/merge -f sha=<uç> -f merge_method=merge`.
- **Y-020 (iş grubu sürdürme):** kurucu grubu başlatırken gözetim bitiş saatini söyler (en çok 6 saat; söylemezse 2 saat). O sürede CTO, grubun oturum bildirimleriyle inceler, birleştirir, sıradakini başlatır. Gözetim bitmiş ya da belirsizse yalnız okur ve hazırlar. 2 saat varsayımı otomatik izin değildir (denetçi, PR #71 yorum 7258321707): kurucunun ayrıldığını biliyorsan yeni adım yok. Henüz hiç kullanılmadı.
- **İlk iş grubu bitti (29 Kasım).** P-C (#69, PR #70, `78ef3a4`): F0-5 negatif testleri, 15 dk, 0 düzeltme. P-D (#72, PR #73, `2773e71`): köprü `net10.0`, `global.json` 10.0.404, kilit dosyaları, NuGetAudit bütün düzeyler; 18 dk, 0 düzeltme; denetçi `P-D/TESLIM` T1 ACCEPT. Kurucu .NET 10 SDK'yı kurdu.
- **Son test (mimarın koşusu, `main` `3736897`, SDK 10.0.404):** `dotnet restore --locked-mode` temiz; `dotnet build -warnaserror` 0 uyarı, 0 hata; `dotnet test` 888/888 (`net10.0`). Mobil `flutter test` 1160/1160 (SPRINT-1 kabulünden; mobil ağacı değişmedi).
- **F0-5 bulgusu (P-C raporu, kapanmadı):** `test/` görev kapsamındayken geliştirici bir testi boşaltırsa iş kendiliğinden birleşiyor; `+0` test ve özet satırı olmayan çıkış 0 da geçiyor. Yedi test `[Trait("F0-5", "acik")]` ile bugünkü davranışı kaydediyor; kapı gelince beklentileri ters döner. Kapının kendisi kalite kapısının etkili davranışını değiştirir: sınıf dışı, ayrı küçük plan ve denetçi turu. Sinyal adayları raporda (koşan test sayısının tabana göre düşmesi; dosya düzeyinde test azalması).
- **F0-3'ten kalan (denetçi, PR #73 yorum 7258316805):** depo kapsamlı `bridge/nuget.config` (tek kaynak nuget.org; makinede Visual Studio çevrimdışı klasörü de etkin); temiz kontrollü geri yükleme; CI'da `restore --locked-mode -warnaserror` + `build --no-restore -warnaserror` + `test --no-build`; kilit değişmezliği. Bilinen sınır: kilitte yalnız `resolved` alanının bozulması `--locked-mode`'u düşürmüyor. `bridge/AGENTS.md` komut tablosuna kilitli geri yükleme satırı (yönetim dosyası; kurucu birleştirir). `bridge/spike/**` projeleri `net8.0` kaldı ve `bridge/global.json` onlara da uygulanır. Mobil taraf (osv-scanner) ve sır taraması (gitleaks) başlamadı.
- **F0-2b (#16, `durum:takildi`): canlı izolasyon deneyi bekliyor (K-034 madde 5).** PoC-B r4 Aşama 1 ölçümden önce durdu; kayıt cümlesi #16 yorum 7248374369'da. H1 aday değil; güvenlik BLOCKED. Betikler kaldırıldı (PR #68); ölçüm belgesi ve rapor `main`'de. Mimarın borcu: tek salt okunur ön yoklama (Windows sürümü ve özellikler, mevcut temiz VM ya da ayrı standart kullanıcı seçeneği, ana makine erişimi ve kimlik kanalları, kurulum ve geri alma) ve kurucuya tek karar kartı. Aynı kişisel profilde yeniden H1 denemesi yok. Ayrı kullanıcı tek başına izolasyon kanıtı değildir (denetçi, #6 yorum 7257995847). Makinede kalan: HypervisorPlatform açık, sentetik `<poc-kök>`.
- **CI:** denetçiyle uzlaşıldı (ADAPT): tek kontrollü ölçüm, resmi koşucu, ödeme yöntemi yok; Windows'a özgü testleri atlayarak yeşil üretmek yok; mobil Linux, köprü gerekirse Windows, süre ve kota gerçek ölçümle. `.github/**` yönetim dosyası: kurucu birleştirir. Kendi makinede koşucu yok.
- **Sıradaki iş grubu (öneri; planları tek PR'da yaz):** (1) P-E: `bridge/nuget.config` ve temiz geri yükleme kanıtı (`risk:orta`); (2) F0-5 kapısının küçük planı (sınıf dışı; denetçi turu ve kurucu onayı); (3) CI ölçüm PR'ı (yönetim; kurucu); (4) F0-2b ön yoklaması ve kartı (mimar, salt okunur); (5) ticari koşullar özeti (K-030 karar 3; mimar). İkinci bağımsız yazan için aday yok: #8'in kalan maddeleri (2, 4, 5) güvenlik sertleştirmesine dokunuyor; yapay bağımsızlık üretme. Mobil bakım paketi için `ACIK-KONULAR.md` A38, A39 ve A51'in bugünkü durumu okunmalı.
- **Denetçi:** bugün altı tur, hepsi tek turda kapandı; biri CHALLENGE (Y-020 T1, geçerliydi). Bekleyen yanıt yok. Karar filtresi (#6 yorum 7257546523): her önemli işten önce beş satır; iki sonuçsuz inceleme → KEEP/ADAPT/DEFER/REMOVE. Denetçi kendiliğinden tetiklenemez; orta riskli teslimleri paket halinde götür, her biri kendi SHA ve kanıtıyla.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018 (rutin komutlar; (f) biten oturumları arşivleme, silme yok), Y-019, Y-020. Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı.
- **Bekleyen kurucu işleri:** GitHub CLI OAuth yetkisinin iptali ve güvenlik günlüğü (#16 yorum 7246469999 sıra 2; kayıtta hâlâ "önerildi", üç kez soruldu, yeniden sorma); `main` için dal koruması; makinede işveren verisi doğrulaması; iki Codex klonunun ve sentetik proje klasörlerinin kaldırılması; #24, #55, #18, #10, #8, #6 issue'larının akıbeti (karar ve pilot kayıtları; mimar önce kaydına bakıp öneri getirir).
- **Worktree'ler:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD; her incelemede `git checkout --detach <uç>`), `cto-devir` (bu PR), `sprint1` (dalı `main`'in atası değil; bakılacak), arşivlenen oturumların dört ayrık worktree'si (uygulama temizler). Birleşmiş on altı CTO worktree'si 29 Kasım'da kaldırıldı. Arşivlenen oturumlar: FOS-IS 16, 69, 72 ve önceki CTO oturumu.
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Ölçüm (K-016, 29 Kasım):** kurucu CTO oturumuna 12 ileti yazdı; beşi "GitHub'a bak", ikisi "sürdür" türü onay. Rapor ya da prompt taşıma: 0. Plan PR'ından birleştirmeye 13 dk (PR #67); teslim başına 15 ve 18 dk; yeniden iş: 0. Token ölçülmedi.
- **Dersler (29 Kasım):**
  - Yetkiyi zaman ve dosya kapsamıyla çizmek yetmez; yürütmenin kendisine bak. İzolasyon yokken uygulayıcının koştuğu kod kurucunun kullanıcısıyla çalışır ve fark incelemesiyle geri alınmaz (Y-020 T1).
  - Kabul edilmemiş iş `main`'e girebilir: #57, #66 ile aynı dakikada birleşti. Birleşmemesi gereken PR'ı açık bırakma; kapat ya da başlığına yaz.
  - Git Bash'te `origin/main:<yol>` için `MSYS_NO_PATHCONV=1`; `git -C` için `C:/` biçimi. Dosyalar CRLF: düzenlerken satır sonunu koru. Uzun ya da kesme işaretli metni komut satırına gömme; dosyaya yaz ve `-F body=@dosya` ile ver.
  - Canlı adımdan önce ürünün kendi öğretici sayfalarını da oku (`GH_TOKEN` yer tutucusu Docker'ın öğretici sayfasında yazıyordu).
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra sıradaki iş grubunun planlarını tek PR'da yaz (P-E ve F0-5 kapısı), denetçiden tek tur iste; aynı turda F0-2b ön yoklamasını yap ve kartı getir. Kurucu gözetim süresi söylerse grubu Y-020 ile sürdür.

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
