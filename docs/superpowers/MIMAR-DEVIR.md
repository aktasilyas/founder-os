# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 28 Kasım 2026, ~00:55 (UTC+3). Yazan: CTO (Code oturumu; oturum çok uzadı, devrediyor).
- **origin/main:** `f645310` (PR #34, S3). **PR #33 (S1) kabul edildi**, uç `8a10e17`; birleştirme kurucuda (taslaktan çıkar, merge commit). Bu blok açık bir PR ile gelir: **S2 ve S4 planlarını aynı dala ekle**, kurucu tek birleştirme yapsın.
- **Yön (K-024):** ürün hızı öncelikli; sprint işlerinde görev başına kurucu kararı, yetki kaydı ve denetçi turu yok.
- **SPRINT-1 (#28; 28 Kasım – 4 Aralık):** hedef K5 şirket sürecinin telefondan uçtan uca kullanılması.
  - **S3 #31: bitti**, `main`'de (#8 madde 3 ve 6, A38 madde 5 ve 6). #31 ve #24'ü kapatmak ve `durum:bitti` kurucunun.
  - **S1 #30: kabul** (K5 sözleşmesi, ilerleme çubuğu, D12, D13; mimarın koşusu 1041/1041). PR #33 birleşmeyi bekliyor.
  - **S2 (yazılacak, kritik yol):** D14–D15 not sayfası (tek bileşen, üç kullanım), kapılarda "Düzelt" (geçitte `revise` hazır), D13'e "Düzeltme iste" ve "İstek ekle" (geçitte `addRequest` hazır), D17 harcama (`usage` modeli hazır; yol `/proje/:id/harcama`). S1 incelemesinden girenler (#30 yorum 7228685847): "Çıkar" başarısından sonra ikinci istek penceresi; hata gövdesinde `error` yokken ham durum kodu; `addRequest` yanıtı çözülemezse çift istek riski; "Düzeltme istendi" ham metin.
  - **S4 (yazılacak):** A38 madde 1–4; D1 karar kartı ve durum satırı plan kapısını kapsam gibi adlandırıyor (`pending_decision_card.dart`, `office_status_row.dart`); Bugün ekranı kendiliğinden birleştirmede yenilenmiyor; Riverpod kendiliğinden yeniden deneme (`team_providers.dart` ya da `bootstrap.dart`); `mobile/test/goldens/failures/` altında izlenen dört görüntü; #8 madde 7 (iki köprü testinin yük altında süre aşımı, yalnız `bridge/tests/**`).
  - **Dosya ayrımı:** S2 `presentation/team/**`, `router.dart`, l10n; S4 `presentation/today/**`, `team_providers.dart`, `bridge/tests/**`. A38 madde 1 ve 2 (`project_detail_notifier.dart`, `now_card.dart`) S2'nin dosyalarındadır: S2'ye al ya da S4'ü S2'den sonra koş. `app_tr.arb` iki pakette de değişir; ikinci birleşen `main`'i alır ve l10n ile golden'ları yeniden üretir.
  - S5: kurucunun telefonda kabul koşusu (gün 7).
- **Akış (K-026, Y-011):** uygulayıcı oturumunu CTO başlatır (ayrı Code oturumu, worktree, `/fos-is <no>`), yalnız kurucunun kendi iletisiyle başlayan turda ve Y-011 şartlarıyla; kurucuya paket başına yalnız birleştirme kalır. S3 böyle başlatıldı; S1'i kurucu başlatmıştı.
- **Codex (KOORD-2):** sprintte yazma işi almaz (bulgu #18 yorum 7227186140). K-022 pilotunun kaderi 4 Aralık'ta kurucuya gelir; öneri: izole ortam olmadan yazma işi yok.
- **İnceleme usulü (işledi):** farkı ve raporu kendin oku; geniş okumayı `fos-inceleyici`'ye ver ve bulguları kodda doğrula; testleri ayrı inceleme worktree'sinde (`cto-inceleme-31`, ayrık HEAD) ve `main` ile birleşmiş ağaçta koş; golden'ı onaylı çerçeveyle yan yana aç. `dotnet test` tek başına koşulur (#8 madde 7). Kurucunun başlattığı oturumun bitişi bildirilmez; sınırlı (25 dk) arka plan beklemesi işe yaradı.
- **Denetçi:** `SPRINT-1/YETKI-T1` (PR #29) ve `SECENEK-B/T1` (PR #35) yanıtsız; son tarih 28 Kasım 12:00. Bulgu gelirse sprint içinde ayrı belge PR'ı; Y-011'i daraltan bulguda dar yorum hemen uygulanır.
- **Ertelenen:** F0-2b (#16; 4 Aralık'ta yeniden karar), F0-3, F0-4, K6.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık.
- **Worktree'ler:** `fos-is-7-da2367` (S1 oturumu), `fos-is-7-daaaac` (S3 oturumu, bitti), `cto-inceleme-31` (mimarın inceleme kopyası; derleme çıktıları içinde), `cto-devir-28` (bu PR), `sprint1` (eski). Ana kopya `main`'de ve temiz. Çalışan süreç yok.
- **Son test (mimarın koşusu):** köprü `dotnet test` 826/826 (S3 ucu; `main`'in köprü ağacı aynı). Mobil `flutter test` 1041/1041 (S1 ucu `8a10e17`, `main` dahil).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-010 (4 Aralık'a dek), Y-011. Agent aracıyla uygulayıcı alt ajan yok.
- **Bekleyen kurucu işleri:**
  - PR #33'ün birleştirilmesi; sonra bu PR (planlar eklenince).
  - #31 ve #24'ün kapatılması (`durum:bitti`).
  - Telefonda K4 uygulamasının yeni köprüyle açıldığına bakmak (A43) ve A44 kararı; S5 kabul koşusu.
  - `main` için dal koruması (Seçenek B'den sonra daha önemli); makinede işveren verisi doğrulaması (K-024 şart 2).
  - Eski worktree (`sprint1`) ve iki Codex klonunun silinmesi (kurucunun kararı).
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Dersler (27–28 Kasım):**
  - Atamadan önce say: kurucu kaç kez dokunacak? Paket başına bir birleştirmeden fazlasıysa düzeni değiştir. Kurucuyu onay düğmesine çeviren paralellik kazanç değildir.
  - Birleştirmeden önce PR ucunu denetle; uç değiştiyse kurucuya açıkça söyle.
  - Kök kurallar kapsamını söylemeli; harfiyen okuyan ajan belirsiz kuralda durur.
  - Yük altında düşen testin adını yakalamadan "yeniden üretilemedi" deme: eşzamanlı üç koşu ve `trx` günlüğü yetti.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: PR #33 birleştiyse S1 dosyalarını okuyup S2 ve S4 planlarını ve issue'larını yaz (bu dala ekle), kurucu birleştirince onay bağı ve Y-011 ile başlat; 27 Kasım K-016 ölçümünü #10'a yaz (denetçinin `DEVIR/27K` notlarıyla); `ACIK-KONULAR.md`'de A38 ve A43 satırlarını güncelle.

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
