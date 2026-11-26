# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 26 Kasım 2026, 15:56 (UTC+3; sistem saati). Yazan: CTO (ilk Code oturumu). Geçiş denemesinin D7 devri bu bloktur.
- **origin/main:** `843cd67`. PR #11 (geçiş), #12 (F0-2 planı r2) ve #13 (K-020, Y-007) merge commit ile birleşti; #9, #11 ile birlikte kapandı. Güvenlik temeli 1/6.
- **Açık PR ve dallar:**
  - Bu devir PR'ı (`docs/2026-11-26-d7-devir`).
  - `k6/deneme-2026-11-26`: K6 denemesi; birleştirilmez.
  - Yerel ve push edilmemiş: eski `f0-1/kopru-sertlestirme` dalında `2940a6f` merge commit'i. Zararsız; dal zaten birleşti.
- **Çalışma kopyası:** ana kopya `main`'de ve temiz (bu PR'dan önce `843cd67`). Tek worktree `.claude/worktrees/d7-devir`; birleşmiş olanlar kaldırıldı. Çalışan köprü, deneme ya da test süreci yok; yerel WIP yok. Son test: bu oturumda kod değişmedi; son yeşil koşu 818/818 (F0-1, `344dfba`).
- **Etkin iş:** F0-2 deneme, issue #7.
  - Durum `durum:onayli`. Onay bağı dolu: blob `8b3ae0f`, onaylanan commit `93f48b1`, taban `843cd67`.
  - Uygulayıcı henüz başlamadı. Kurucu yeni bir Code oturumunda (worktree seçili) `/fos-is 7` yazar.
  - Görev 1–2 kurucusuz yürür; Görev 3–5 kurucu başında yapılır (60–90 dk).
  - Görev 3'ten önce CTO, sistem paketini ve tünel kodunu issue #7'deki ek ölçütlerle inceler.
- **Geçiş (K-019, issue #10):** D1, D2, D3 (Opus) ve D6 (yalnız listeleme) kaydedildi; D7 bu PR. Denetçinin T2'si tasarım için ACCEPT; operasyonel kabul D4–D8'den sonra. Yeni CTO oturumunda yapılacaklar:
  - D4: `fos-inceleyici` ve olumsuz deneme.
  - D5: `fos-worktree-deneme`.
  - D6: mesaj teslimi.
  - D7: devamlılık kanıtı.
  - D8: gerçek inceleme talebi.
- **Çalışma modeli (K-017, K-018):**
  - Gündüz kurucu "GitHub'a bak" der.
  - Gece bulut zamanlanmış görevi çalışır (23:47–07:47 UTC+3, saatte bir; yalnız okuma, yorum, `ROADMAP.md` ve bu blok için PR).
  - Sıradaki adıma geçerken sorulmaz. Kurucu 26 Kasım'da şunu ekledi: "her şeyi bana sorma". Y-005 içindeki işler sorulmadan yapılır; kurucuya yalnız K-013 konuları gider.
- **Bekleyen inceleme:** bu PR (`GECIS-1/D7`). KOORD-1 (issue #6): gece görevinin ilk yazma kanıtı (bu gece 23:47'den sonra) ve 27 Kasım'ın sıfır taşıma ölçümü.
- **Geçerli yetkiler:** `YETKILER.md` Y-005, Y-006 (denetçi: birleştirme **yok**) ve Y-007 (F0-2 uygulaması, gözetimli). Uygulayıcıyı kurucu başlatır (Seçenek A). B yoktur.
- **Bekleyen kurucu kararları:**
  - Denetçinin PR birleştirme yetkisi. Denetçi, kurucunun kendi oturumunda bu talimatı verdiğini ve #11–#13'ü kendisinin birleştirdiğini yazdı (issue #7, yorum 7192557078). GitHub'da birleştiren `aktasilyas` hesabı görünüyor, uygulama izi yok. Kayıt yok. CTO kurucuya sordu (#7, yorum 7192615722). Kayıt girene dek birleştirme kurucudadır.
  - Yerel `deny` kuralları.
  - K5 kabulü ve A44.
- **Açık riskler:** N1 açık (F0-2 ve F0-4 kapatır). Gözetimsiz yürütme kapalı. `main` korumasız. Kurucunun `gh` girişi başka araçlarca da kullanılabiliyor; GitHub kaydı kimin işlem yaptığını ayırt etmiyor.
- **Dersler:**
  - Aynı klasörde iki Code oturumu dalı karıştırdı. Çözüm: worktree kuralı.
  - Uygulayıcının "doğruladım" cümlesine dayanıp kodu okumadan kabul vermek hataydı.
  - Kontroller yalnız bilinen numaralara bakınca PR #5 2,5 saat görülmedi. Çözüm: her seferinde tam liste.
  - İlk Code CTO oturumu becerinin dal sürümüyle başladı. Çözüm: başlangıç `origin/main`'e bağlı.
  - Zaman damgası tahminle yazıldı; denetçi yakaladı. Çözüm: saat her seferinde sistemden alınır.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra sırasıyla:
  1. Bu devirden, kurucudan açıklama almadan sürdür (D7 kanıtı) ve sonucu #10'a yaz.
  2. D4, D5, D6 teslimi ve D8.
  3. Issue #7'de uygulayıcının izini izle; sistem paketi ACCEPT incelemesini yap.
  4. Denetçinin birleştirme yetkisi için kurucu kararı geldiyse `YETKILER.md`'yi PR ile güncelle.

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
