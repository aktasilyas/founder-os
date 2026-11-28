# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 28 Kasım 2026, öğle (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `ed6b18a` (PR #40, S2). Bu blok PR #43 ile gelir.
- **Yön (K-024):** ürün hızı öncelikli; sprint işlerinde görev başına kurucu kararı, yetki kaydı ve denetçi turu yok. **K-027:** hazır varlık satışı gelir modeli adayı. **K-028:** önce hazır çözüm; yeni yetenek planında "Hazır seçenekler" bölümü.
- **SPRINT-1 (#28; 28 Kasım – 4 Aralık): kod paketlerinin dördü de `main`'de.**
  - S1 #30 (PR #33), S3 #31 (PR #34), S4 #38 (PR #41, uç `8b7adf5`), S2 #37 (PR #40, uç `189aee1`; bir düzeltme turu R1). Dördünü de kapatmak ve `durum:bitti` kurucunun; #24 de S3 ile karşılandı.
  - **Sırada S5:** kurucunun telefonda kabul koşusu. Denetim listesi `plans/2026-11-28-sprint-1-s5-kabul-kosusu.md`. Kusur çıkarsa tek düzeltme paketi (S6) planla.
  - S5'te bakılacak açık nokta: A38 madde 1'in (proje ekranı ilk açılışta ~20 sn boş) nedeni kanıtlanamadı; istemci o arada "Akışa bağlanılıyor…" gösteriyor. Listenin 3. satırı bunu ölçer.
- **Akış (K-026, Y-011):** uygulayıcı oturumunu CTO başlatır, yalnız kurucunun kendi iletisiyle başlayan turda. **Model:** yalnız CTO Fable ile çalışır; uygulayıcı oturumu `model` açıkça verilerek açılır (varsayılan Opus 5.5, küçük işte Sonnet 5.5). `model` boş bırakılırsa CTO'nunkini devralır.
- **Codex (KOORD-2):** sprintte yazma işi almadı. K-022 pilotunun kaderi 4 Aralık'ta kurucuya gelir; öneri: izole ortam olmadan yazma işi yok.
- **İnceleme usulü (işledi):** farkı ve raporu kendin oku; geniş okumayı `fos-inceleyici`'ye ver ve bulguları kodda doğrula; testleri `cto-inceleme-31` worktree'sinde (ayrık HEAD), paralel paketlerde iki ucu yerelde birleştirip koş. Birleşmeden sonra `main` ağacını test ettiğin ağaçla karşılaştır (ağaç SHA'sı).
- **Denetçi:** `REUSE-FIRST / CTO-T1` (#28): mimar yanıtladı (7228864278, 7228877038, 7228920044); denetçinin tur 2 yanıtı bekleniyor (son tarih 29 Kasım 12:00). `SPRINT-1/YETKI-T1` ve `SECENEK-B/T1` yanıtsız kaldı.
- **4 Aralık'ta kurucuya gelecek kararlar:** F0-2b (#16; girdi: hazır sandbox ile yalın WSL2 dağıtımının karşılaştırma PoC'si), K-022 Codex pilotu, sprint sonrası sıra (F0-3, F0-4, K6).
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık.
- **Worktree'ler:** `cto-durum` (bu PR), `cto-inceleme-31` (inceleme kopyası, ayrık HEAD), `cto-s2-s4`, `cto-k027`, `cto-y012` (işleri birleşti), `determined-snyder-0d5391` (S2 oturumu), `priceless-nash-788467` (S4 oturumu), `fos-is-7-da2367`, `fos-is-7-daaaac`, `sprint1` (eski). Ana kopya `main`'de ve temiz. Çalışan süreç yok.
- **Son test (mimarın koşusu):** mobil `flutter test` 1132/1132, köprü `dotnet test` 826/826; test edilen ağaç `main` `ed6b18a` ile aynı (ağaç `04b5be1`).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-010 (4 Aralık'a dek), Y-011. Y-012 (tek gece) 28 Kasım 10:00'da bitti; kullanılmadı (CTO oturumu ve uygulayıcılar kullanım sınırında durdu); "Biten" tablosuna taşınmalı.
- **Bekleyen kurucu işleri:**
  - S5 kabul koşusu; A44 kararı (koşudan önce).
  - #30, #31, #37, #38 ve #24'ün kapatılması (`durum:bitti`).
  - `main` için dal koruması; makinede işveren verisi doğrulaması (K-024 şart 2).
  - Biten oturumların arşivlenmesi ve eski worktree'lerin, iki Codex klonunun kaldırılması (kurucunun kararı).
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Açık süreç işleri (mimarda):** zamanlanmış görev canlı CTO oturumuyla aynı talebi çift yanıtladı (#6 yorum 7228920270; istem düzeltilecek). 28 Kasım K-016 ölçümü #10'a yazılacak. Y-012 "Biten"e taşınacak (`YETKILER.md` PR'ı, kurucu birleştirir).
- **Dersler:**
  - Paralel paketlerde ortak dosyayı (l10n, golden testi, fikstür) tek pakete ver; S2 ve S4 böyle çakışmasız birleşti.
  - Dosya desenini açık yaz: "`D1*.png`" `D13`–`D17`'yi de kapsıyordu.
  - Uygulayanın "push edildi" sözünü `git ls-remote` ile doğrula; S2'de dal `origin/main`'i izliyordu ve üç commit yalnız yerelde kaldı.
  - Kullanım sınırı gece planını boşa çıkarır: gözetimsiz sürdürme yetkisi verilse de oturum sınırdaysa hiçbir şey koşmaz.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: S5 sonucuna bak (#28); kusur varsa S6 planı; yoksa sprint kapanışı ve 4 Aralık karar kartlarının hazırlığı.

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
