# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 26 Kasım 2026, 15:46 (UTC+3; sistem saati). Yazan: CTO (ilk Code oturumu). Önceki sürümdeki "~15:50" tahmindi; o sürüm ~15:35'te yazılmıştı.
- **origin/main:** `2b8a43c`. F0-1 birleşti (PR #4, squash `9c1ec11`). Güvenlik temeli 1/6.
- **Açık PR ve dallar:**
  - PR #11 (geçiş, r2). PR #9'un iki commit'ini de içerir; #11 merge commit ile birleşirse #9 kendiliğinden kapanır.
  - F0-2 onay kaydı PR'ı `docs/2026-11-26-f0-2-onay` (K-020, Y-007; #11'in üstüne kurulu, ondan sonra birleşir).
  - PR #12 `docs/2026-11-26-f0-2-deneme-plani` (F0-2 deneme planı, r2).
  - `k6/deneme-2026-11-26` (K6 denemesi; birleştirilmez).
  - Yerel ve push edilmemiş: eski `f0-1/kopru-sertlestirme` dalında `2940a6f` merge commit'i. Zararsız; dal zaten birleşti.
- **Çalışma kopyası:** ana kopya `main`'de ve temiz. CTO belge işlerini `.claude/worktrees/` altındaki worktree'lerde yapar (`f0-2-plan`, `cto-gecis`, `f0-2-onay`). Çalışan köprü, deneme ya da test süreci yok. Yerel WIP yok.
- **Geçiş (K-019, issue #10):** D1, D2, D3 (Opus) ve D6 (yalnız listeleme) kaydedildi. D4, D5, D7 ve D8 bu PR birleştikten sonra yeni oturumda yapılacak. Denetçinin T1'i PARTIAL_ACCEPT; düzeltmeler r2'de, T2 istendi.
- **Etkin iş:** uygulama yok. F0-2 deneme planı r2 kabul edildi (denetçi `F0-2/T2` ACCEPT) ve kurucu onayladı (K-020, Y-007). Sıra: PR #11, #12 ve bu kayıt PR'ı birleşince issue #7 `durum:onayli` olur; kurucu yeni bir Code oturumunda (worktree seçili) `/fos-is 7` yazar. Görev 3–5 için kurucunun 60–90 dakikası gerekir.
- **Çalışma modeli (K-017, K-018):**
  - Gündüz kurucu "GitHub'a bak" der.
  - Gece bulut zamanlanmış görevi çalışır (23:47–07:47 UTC+3, saatte bir; yalnız okuma, yorum, `ROADMAP.md` ve bu blok için PR).
  - Sıradaki adıma geçerken sorulmaz. Kurucu 26 Kasım'da şunu ekledi: "her şeyi bana sorma". Y-005 içindeki işler sorulmadan yapılır; kurucuya yalnız K-013 konuları gider.
- **Bekleyen inceleme:** yok (PR #11 ve #12 T2 ACCEPT). KOORD-1 (issue #6) için gece görevinin ilk yazma kanıtı ve 27 Kasım'ın sıfır taşıma ölçümü bekleniyor.
- **Geçerli yetkiler:** `YETKILER.md` Y-005, Y-006 ve Y-007 (F0-2 uygulaması, gözetimli). Uygulayıcıyı kurucu başlatır (Seçenek A). B yoktur.
- **Bekleyen kurucu kararları:**
  - Merge sırası: PR #11 (merge commit; #9 kendiliğinden kapanır), sonra #12, sonra bu kayıt PR'ı.
  - Yerel `deny` kuralları.
  - K5 kabulü ve A44.
- **Açık riskler:** N1 açık (F0-2 ve F0-4 kapatır). Gözetimsiz yürütme kapalı. `main` korumasız. Bir beceri `main`'de olmadan da okutulabilir; `fos-cto` artık bu durumda salt okunur kalır.
- **Dersler:**
  - Aynı klasörde iki Code oturumu dalı karıştırdı. Çözüm: worktree kuralı.
  - Uygulayıcının "doğruladım" cümlesine dayanıp kodu okumadan kabul vermek hataydı.
  - Kontroller yalnız bilinen numaralara bakınca PR #5 2,5 saat görülmedi. Çözüm: her seferinde tam liste.
  - İlk Code CTO oturumu becerinin dal sürümüyle başladı. Çözüm: başlangıç `origin/main`'e bağlı.
  - Zaman damgası tahminle yazıldı; denetçi yakaladı. Çözüm: saat her seferinde sistemden alınır.
- **Yeni oturumun ilk görevi:** `/fos-cto`; sonra denetçi yanıtları (PR #11, #12), ardından PR #11 birleştiyse D4, D5, D7 ve D8.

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
