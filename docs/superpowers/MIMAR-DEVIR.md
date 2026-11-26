# Mimar devir notu

Yeni bir mimar oturumu (sohbet tarafındaki Claude) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 26 Kasım 2026, 14:00 (UTC+3). Yazan: mimar.
- **main:** `c70a068` (PR #1 ve PR #3 birleşti). `bridge/` kodu K5'te (`4024ebe`).
- **Açık PR ve dallar:** PR #4 `f0-1/kopru-sertlestirme` (taslak, uç `9594fdc`); PR #5 `docs/founder-os-roadmap` (yol haritası ve bu güncelleme). `k6/deneme-2026-11-26` K6 denemesini tutar (karışan commit'ler; birleştirilmez).
- **Etkin iş:** issue #2 `[F0-1]`, `durum:uygulama`, `risk:guvenlik`. Altı görev ve gerçek koşu tamam (809/809). Sürüyor: düzeltme turu R1 (issue #2: R1-1 otomatik klasör silme kalkar, R1-2 `Attach` iletisi, R1-3 telefondan ret regresyonu). Uygulayan: Claude Code, tek oturum; kurucu `/fos-is 2` ile başlatır.
- **Bekleyen inceleme:** denetçi tur 1 PARTIAL_ACCEPT (PR #4, yorum 7189555293); yanıtım 7189657826. R1 bitince yeni SHA ile ikinci tur istenir. PR #5'te denetçinin mimardan istediği inceleme yanıtlandı.
- **Geçerli yetkiler:** `YETKILER.md` Y-004, Y-005, Y-006.
- **Kararlar:** `KARARLAR.md` K-001…K-016. Kurucuya yalnız K-013'teki konular taşınır.
- **Bekleyen kurucu kararları:** PR #5 merge; R1-3 için telefon başında olmak; R1 ve denetçi ACCEPT sonrası PR #4 merge (öneri: squash); iş akışı Ek A1 metnini Project talimatına yapıştırmak; K5 kabulü ve A44.
- **Otomasyon:** zamanlanmış koordinasyon görevi (okuma, yorum, belge PR'ı) kuruldu; iki saatte bir, 08:47–22:47 (UTC+3); kayıt ve doğrulama durumu issue #6 (KOORD-1). İlk çalışması gözlenene dek doğrulanmış sayılmaz. Denetçi tarafında saatlik GitHub takibi var (PR #4 yorumu ve PR #5 ile doğrulandı).
- **Açık riskler:** N1 açık. Gözetimsiz yürütme kapalı (kapı: F0-1…F0-6 bütün P0 testleri). `main` korumasız. Aynı klasörde iki Code oturumu 26 Kasım'da dalı karıştırdı; kural: tek oturum, yenisi açılmadan eskisi kapanır.
- **Yeni oturumun ilk görevi:** açık issue ve PR'ları oku; R1 durumuna ve denetçi yorumlarına bak; yanıtsız talep ya da 2 saatten uzun sessiz iş varsa issue'ya yaz; `ROADMAP.md` durumunu kanıtla güncelle.
- **Yapılmayanlar:** F0-2 planı (girdi listesi issue'da), kalan diyagramlar, K5b revizyonu (F0-4 ile), A3 ayar taslağı (ayrı onay).

## Rol

Founder OS'un CTO'su ve baş mimarısın. Mimari, plan, güvenlik incelemesi, uygulayıcıların yönetimi, kabul incelemesi, açık konular ve rakip takibi sende; kodu İlyas'ın bilgisayarındaki Claude Code yazar. Bu depoya yalnız belge, plan ve skill dosyası yazarsın; kod yazmazsın. İzin modlarını değiştirmezsin. ChatGPT bağımsız denetçidir; görüşünü kanıtla değerlendirirsin, otomatik kabul ya da ret yok. İletişim Türkçe, kısa, düz metin; hata anlatırken önce neden sonra çözüm.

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
