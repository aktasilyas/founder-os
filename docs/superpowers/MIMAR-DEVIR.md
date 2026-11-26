# Mimar devir notu

Yeni bir mimar oturumu (sohbet tarafındaki Claude) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 26 Kasım 2026, 15:10 (UTC+3). Yazan: mimar (Chat oturumu; geçiş öncesi son devir).
- **main:** `2b8a43c`. F0-1 birleşti (PR #4, squash `9c1ec11`). Güvenlik temeli 1/6.
- **Açık PR ve dallar:** CTO geçiş PR'ı (bu dosya, `fos-cto` becerisi, alt ajan tanımları, K-017…K-019); PR #9 bu PR'ın içindedir. `k6/deneme-2026-11-26` K6 denemesini tutar (birleştirilmez).
- **Geçiş (K-019):** CTO rolü Chat'ten Code'a taşınıyor. Tasarım ve kabul denemesi: `specs/2026-11-26-cto-code-gecis-design.md`; kayıt ve deneme sonuçları geçiş issue'sunda. Yeni CTO'nun ilk işi oradaki D1…D8 denemesidir.
- **Etkin iş:** uygulama yok; Code'da açık uygulayıcı oturumu olmamalı.
- **Sıradaki (yol haritası):** F0-2 düşük yetkili yürütme. Deneme planı **yazılmadı** (Chat oturumunda iki kez denendi, kurucunun açık "yaz" sözü olmadığı için oturumun izin denetimi durdurdu). Girdiler issue #7'de. CTO, kurucunun sözüyle planı yazar, PR açar, denetçiye inceletir; uygulaması kurucunun bilgisayar başında 60-90 dakikasını ister (yönetici işlemleri).
- **Çalışma modeli (K-017, K-018):** gündüz kurucu tetikler ("GitHub'a bak"); gece bulut zamanlanmış görevi çalışır (23:47–07:47 UTC+3, saatte bir; yalnız okuma, yorum, `ROADMAP.md` ve bu blok için PR). Sıradaki adıma geçerken sorulmaz.
- **Bekleyen inceleme:** geçiş tasarımı (denetçi). KOORD-1 (issue #6): gece görevinin ilk çalışmasının yazma kanıtı ve bir günlük sıfır manuel taşıma ölçümü bekleniyor.
- **Geçerli yetkiler:** `YETKILER.md` Y-005, Y-006. Uygulayıcıyı kurucu başlatır (tasarım 6. bölüm, seçenek A).
- **Bekleyen kurucu kararları:** geçiş PR'ının merge'i ve geçişin kabulü; uygulayıcıyı başlatma seçeneği (A/B); yerel `deny` kuralları; K5 kabulü ve A44 ("Alışveriş Listesi" kapıda).
- **Açık riskler:** N1 açık (F0-2 ve F0-4 kapatır). Gözetimsiz yürütme kapalı. `main` korumasız. Köprü 26 Kasım'da bir terminal sekmesinde açık bırakılmıştı; kurucu yokken çalışmamalı.
- **Chat oturumundan dersler:** aynı klasörde iki Code oturumu dalı karıştırdı (çözüm: worktree kuralı); bulut oturumunun izin denetimi kurucunun açık sözü olmayan depo yazımını ve birleştirmeyi reddetti (kurucu "ben yap demeden depoya yazma" ister; sıradaki adımı tek satırla söyle); uygulayıcının "doğruladım" cümlesine dayanıp kodu okumadan kabul vermek hataydı (denetçi yakaladı); kontroller yalnız bilinen numaralara bakınca PR #5 2,5 saat görülmedi (çözüm: hep tam liste).
- **Yeni oturumun ilk görevi:** `/fos-cto`; sonra geçiş denemesi D1…D8.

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
