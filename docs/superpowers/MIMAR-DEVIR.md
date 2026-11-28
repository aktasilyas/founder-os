# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 28 Kasım 2026, 04:50 (UTC+3). Yazan: mimarın zamanlanmış koordinasyon koşusu (yalnız GitHub'dan okunan durum; yerel worktree, oturum ve test satırları doğrulanmadı, önceki CTO sürümünden kalmadır).
- **origin/main:** `8e62249` (PR #42, Y-012). `fa307cb`'den beri birleşenler: PR #36 (S2 ve S4 planları), PR #39 (K-027, K-028), PR #42 (Y-012).
- **Yön (K-024):** ürün hızı öncelikli; sprint işlerinde görev başına kurucu kararı, yetki kaydı ve denetçi turu yok.
- **SPRINT-1 (#28; 28 Kasım – 4 Aralık):** hedef K5 şirket sürecinin telefondan uçtan uca kullanılması.
  - **S1 #30 ve S3 #31: bitti**, `main`'de. #30, #31 ve #24'ü kapatmak ve `durum:bitti` kurucunun.
  - **S2 #37 (kritik yol):** not sayfası (D14–D15; kapıda "Düzelt", D13'te "Düzeltme iste" ve "İstek ekle"), D17 harcama, A38 madde 1–2, S1 incelemesinden giren dört bulgu. Plan `plans/2026-11-28-sprint-1-s2-not-sayfasi-harcama.md`.
  - **S4 #38:** D1'de plan kapısı, A38 madde 3–4, Bugün ekranının kendiliğinden birleştirmede yenilenmesi, Riverpod yeniden denemesi, izlenen golden hata görüntüleri, #8 madde 7. Plan `plans/2026-11-28-sprint-1-s4-bugun-ve-bakim.md`.
  - **İki paket aynı anda koşar; yazma kapsamları ayrıktır** (Y-011 şart 6). l10n ve `screens_golden_test.dart` yalnız S2'nin; S4 yeni metin eklemez, yalnız `D1*.png` üretir. Önce birleşen birleşir; ikincisi teslim görevinde `main`'i merge commit ile alır.
  - **İkisi de `durum:uygulama`, iki oturum da 01:24'te kullanım sınırında durdu; 04:50'ye dek yeni commit ya da yorum yok.**
    - S4: Görev 1–6 bitti ve uzakta (taslak PR #41, uç `5eabae4`; [durma notu](https://github.com/aktasilyas/founder-os/issues/38#issuecomment-7229303393)); kalan Görev 7 (teslim). Ön denetim temiz ([7230440102](https://github.com/aktasilyas/founder-os/issues/38#issuecomment-7230440102)); kabul incelemesi ve test CTO'da.
    - S2: Görev 1–4 bitti diye bildirildi ([7229295977](https://github.com/aktasilyas/founder-os/issues/37#issuecomment-7229295977)), ama **uzakta yalnız Görev 1 var** (taslak PR #40, uç `53d847b`); `787366c`, `33dbe7b`, `def38bf` push edilmemiş görünüyor ([bulgu 7230439857](https://github.com/aktasilyas/founder-os/issues/37#issuecomment-7230439857)). Kalan Görev 5–7. Rapordaki mimar sorusu ("Düzeltmeye gönderdin" metninin yeri) push gelince yanıtlanır.
  - S5: kurucunun telefonda kabul koşusu (gün 7).
- **Akış (K-026, Y-011):** uygulayıcı oturumunu CTO başlatır (ayrı Code oturumu, worktree, `/fos-is <no>`), yalnız kurucunun kendi iletisiyle başlayan turda; kurucuya paket başına yalnız birleştirme kalır.
- **Codex (KOORD-2):** sprintte yazma işi almaz (bulgu #18 yorum 7227186140). K-022 pilotunun kaderi 4 Aralık'ta kurucuya gelir; öneri: izole ortam olmadan yazma işi yok.
- **İnceleme usulü (işledi):** farkı ve raporu kendin oku; geniş okumayı `fos-inceleyici`'ye ver ve bulguları kodda doğrula; testleri ayrı inceleme worktree'sinde (`cto-inceleme-31`, ayrık HEAD) ve `main` ile birleşmiş ağaçta koş; golden'ı onaylı çerçeveyle yan yana aç. `dotnet test` tek başına koşulur (S4 birleşene dek).
- **Denetçi:** `REUSE-FIRST / CTO-T1` (#28 yorum 7228644181) mimarın yanıtını bekliyordu; yanıt #28'de. `SPRINT-1/YETKI-T1` (PR #29) ve `SECENEK-B/T1` (PR #35) yanıtsız kaldı; bulgu gelirse ayrı belge PR'ı, Y-011'i daraltan bulguda dar yorum hemen uygulanır.
- **Ertelenen:** F0-2b (#16; 4 Aralık'ta yeniden karar), F0-3, F0-4, K6.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık.
- **Worktree'ler:** `cto-s2-s4` (bu PR), `cto-inceleme-31` (mimarın inceleme kopyası), `fos-is-7-da2367` (S1, bitti), `fos-is-7-daaaac` (S3, bitti), `sprint1` (eski). Ana kopya `main`'de ve temiz (`fa307cb`). Çalışan süreç yok.
- **Son test (mimarın koşusu):** köprü `dotnet test` 826/826; mobil `flutter test` 1041/1041 (S1 ucu `8a10e17`, `main`'in ağacıyla aynı).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-010 (4 Aralık'a dek), Y-011, Y-012 (yalnız 28 Kasım 10:00'a dek; sonra kendiliğinden biter). Agent aracıyla uygulayıcı alt ajan yok.
- **Bekleyen kurucu işleri:**
  - S2 ve S4 PR'larının (#40, #41) birleştirilmesi: ikisi de taslak, kabul yok; henüz birleştirilebilir değil.
  - #30, #31 ve #24'ün kapatılması (`durum:bitti`).
  - Telefonda K4 uygulamasının yeni köprüyle açıldığına bakmak (A43) ve A44 kararı; S5 kabul koşusu.
  - `main` için dal koruması; makinede işveren verisi doğrulaması (K-024 şart 2).
  - Biten oturumların ve eski worktree'lerin (`sprint1`, iki `fos-is-7-*`), iki Codex klonunun kaldırılması (kurucunun kararı).
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Dersler:**
  - Atamadan önce say: kurucu kaç kez dokunacak? Paket başına bir birleştirmeden fazlasıysa düzeni değiştir.
  - Paralel paketlerde ortak dosyayı (l10n, golden testi, test fikstürü) tek pakete ver; "ikinci birleşen yeniden üretir" son çaredir.
  - Birleştirmeden önce PR ucunu denetle; uç değiştiyse kurucuya açıkça söyle.
  - Yük altında düşen testin adını yakalamadan "yeniden üretilemedi" deme.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: S2 worktree'sinde yerel commit'lerin durduğunu ve push edildiğini doğrulat (#37 bulgusu); iki oturumu kurucunun iletisiyle başlayan turda sürdür (S2 Görev 5, S4 Görev 7); teslimleri incele; 28 Kasım K-016 ölçümünü #10'a yaz.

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
