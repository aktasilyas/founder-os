# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 30 Kasım 2026, öğleden önce (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `a40ae89`. Açık PR: yalnız #99 (GECE-1, isteğe bağlı; kurucu birleştirir) ve bu devir PR'ı. Etkin uygulayıcı oturumu yok. Köprü kapalı. Ana kopya `main`'de ve temiz.
- **Yön:** K-044, odak Founder OS: ana akış (fikir → ajan ekibi → ürün) önce, Ink Kit yan hat. K-045 ve K-046: Codex Cloud sınıf içi sürekli uygulayıcı (Y-027). Yerel Codex yok.
- **Bugün biten (30 Kasım):**
  - **MA-1 ve MA-2** (#119, #120; PR #122, #121): doğrulaması iki kez düşen iş telefondan "Geliştiriciye geri gönder" ile kurtarılır; retry isteğe bağlı not alır, klasör ya da depo yoksa 409 `MissingRepo`.
  - **RADAR-1** (#126, PR #131): "go" fikirden doldurulmuş yeni proje sayfası. K-024 yüzünden yalnız sentetik fikirle.
  - **HAFIZA-1** (#124, PR #127, Codex), **HAFIZA-2** (#130, PR #134, Codex): bilinen kalite bulgu kategorileri sabit ders metinlerine eşlenir; `Spec` ve `Develop`/`Initial` istemlerine "Geçmiş dersler" girer. Ham bulgu metni hiçbir isteme taşınmaz (denetçinin T1 bulgusu).
  - **BAKIM-1** (#133, PR #135, Codex): köprü testleri Linux'ta 0 hata (3 görünür Windows atlaması); git güvenlik testleri Linux'ta da koşar.
  - **Ink Kit ÜRÜN-1a** (#114; özel depo `aktasilyas/ink-kit` PR #1, kurucu birleştirdi): `ink_core`, `ink_canvas`, örnek. ÜRÜN-1b (#116) planı `main`'de, yalnız boş kapasiteyle.
  - Talep araştırması ve Android kalem hatası notu #111'de (ödeyen talep kanıtlanmadı).
- **Son test (mimarın koşuları, Windows):** köprü 1127/1127 (`19a71b0`, BAKIM-1 ucu), telefon 1275/1275 (`8f579e6`, RADAR-1 ucu). Codex Linux: 1124 geçti, 3 atlandı, 0 düştü.
- **Codex ölçümü (K-045, K-046):** üç iş, üç tek teslim, düzeltme turu 0. Kurucu yükü: ortamı bir kez kurmak, her görevde istemi yapıştırmak, bitince "PR oluştur" ve "GitHub'a bak". Codex Cloud mimara bildirim göndermez; teslimi mimar ancak kurucunun iletisiyle görür.
- **Bulgular:**
  - Korumalı dosya çıkmazı gerçek akışta oluşmaz: korumalı adlar köprünün `.git/info/exclude` bloğunda; yalnız `git add -f` ile oluşur, ajanın git izni yok. Karar kartı gerekmedi.
  - Kararsız test adayı: `JobWorkerTests.Recovery_survives_a_refused_interrupted_save_and_keeps_serving(containment)` (MA-1 raporu).
  - İstek gövdesi okuma sınırı ve gerçek depo doğrulaması ileride bakım konusu (denetçi, #122).
- **Sıradaki (öneri):** (1) Ana akışta kalan en küçük işlevsel eksik koddan seçilir; F0 kapısı açılmadan gerçek kullanım yok. (2) HAFIZA-3 adayı: dersleri telefonda göstermek ya da kategori listesini genişletmek (sabit metin kuralı sürer). (3) Codex'e sıradaki bağımsız iş. (4) Y-020 gözetim penceresi: kurucu bitiş saati söylerse Claude işleri bildirimle sürer.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027. Y-026 bitti. Y-025 yürürlükte değil (PR #99). Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projeyle; gerçek fikir ve gerçek proje yasak. N1, B2, B4 ve A54 açık. Gözetimsiz yerel çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Worktree artıkları:** `.claude/worktrees/` altında mimarın inceleme ve belge kopyaları (`cto-*`) ile eski uygulayıcı worktree'leri. Temizlik sonraki oturumda `git worktree remove` ile yapılır; uygulayıcı oturumları (FOS-IS 119, 120, 126) arşivlenebilir.
- **Dersler:**
  - Kalite bulgusu gibi dinamik metni başka projenin istemine taşımadan önce içeriğini koddan oku (HAFIZA-2 T1).
  - "Windows'a özgü" demeden önce testin neden düştüğünü doğrula (BAKIM-1 T1).
  - Bir çıkmaz için kart yazmadan önce gerçek akışta oluşup oluşmadığını koddan kontrol et.
- **Yeni oturumun ilk görevi:** `/fos-cto`; açık PR ve issue'ları oku, worktree artıklarını temizle, "Sıradaki" (1)'den başla.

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
