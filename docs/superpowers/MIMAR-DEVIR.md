# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 27 Kasım 2026, 21:25 (UTC+3). Yazan: CTO (Code oturumu; bağlam özetlendiği için devrediyor).
- **origin/main:** `bbaf449` (PR #23 ve #26 birleşti). Bu PR birleşince K-024 ve Y-010 geçerli olur.
- **Yön (K-024, kurucu, 27 Kasım akşamı):** ürün hızı öncelikli. Süreç yükü azaltıldı: sprint işlerinde görev başına ayrı kurucu kararı, yetki kaydı ve denetçi turu yok. Kurucu ayrıca: "sonraki aşamalarda sürekli altyapıyla uğraşmayalım, sağlam olsun".
- **SPRINT-1 (#28; 28 Kasım – 4 Aralık):** hedef, K5 şirket sürecinin telefondan uçtan uca kullanılması. Paketler:
  - S1 (Claude Code, `mobile/`): K5 sözleşmesinin veri katmanı, yeni ilerleme çubuğu, D12 yapım, D13 yol haritası.
  - S3 (Codex): B-1 madde 6 (iki rapordaki adres ve yol; satırlar k3 74, 126, 128 ve m2 192) ile #8'in güvenlik katmanına dokunmayan maddeleri (3 ve 4). Madde 2 ve 5 sınıf dışıdır (`ProcessContainment`, `GitCliClient`, `LocalRequest`); #8'de kalır.
  - Codex'e ilk yarıda ek iş: A38'in proje ekranına dokunmayan kusurları (D1, Projeler listesi, D5). Dosya listesi S1 ile çakışmamalı.
  - S2 (Claude Code, S1 birleşince): D14–D15 not sayfası, D17 harcama. S4 (Codex, S1 birleşince): A38'in proje ekranındaki kusurları.
  - S5: kurucunun telefonda kabul koşusu (gün 7).
- **Paketler henüz yazılmadı.** `fos-is` becerisi plan dosyası, plan blob'u ve taban SHA ister; bu yüzden her paket kısa bir plan dosyası ve `[SPRINT-1/…]` başlıklı issue alır. S1 ve S3 planları tek PR'da gelir (kurucu için tek birleştirme). Sınıf içi işte `durum:onayli` etiketini mimar koyar (K-024).
- **İnceleme:** sınıf içi PR'larda tek inceleme mimarındır; testleri kabulden önce mimar da koşar (CI yok). Denetçi yalnız sınıf dışı işlere ve yönetim PR'larına bakar; sprint sonunda iki PR'ı örnekler. Birleştirme kurucuda ya da Y-008.
- **Ertelenen:** F0-2b (#16; 4 Aralık'ta yeniden karar). F0-2b-1 planı iki turda kabul almadı; PR #27 kapatıldı, dal `docs/2026-11-27-f0-2b-1-plan` (`76fdf97`) kayıt olarak duruyor. Açık bulgular #16'da: vekilden bağımsız fail-closed hedef sınırı, öz denetimin gerçek kafeste yapılması, git paketi karantinası. F0-3, F0-4, K6 da ertelendi. PR #25 (P4) kapatıldı; dal `docs/2026-11-27-koord-2-p4-plan` (`82085de`).
- **Köprü kullanım kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle; araştırma aşaması gerçek fikirle koşulmaz. N1, B2 ve B4 açık.
- **Codex düzeni:** kurucu başlatır; iş ve rapor GitHub'dan geçer. Y-010: "Onay iste" kipi, kendi klonu, onaylayıcı kullanıcı; salt okunur `gh api` GET kalıcı izinli olabilir, yazan komutlar tek seferlik onayla. Her paket için mimar yeni bağımsız klon hazırlar (uzak depo `origin`, ayrık HEAD). Eski klon `founder-os-codex-p1` duruyor; silme kurucunun kararı.
- **Worktree'ler:** `fos-is-7-daaaac` ve `fos-is-7-da2367` (bitmiş #7 oturumları; kurucu arşivler). Ana kopya `main`'de ve temiz. Çalışan süreç yok; yerel WIP yok.
- **Son test:** `dotnet test` 822/822 (mimarın koşumu, `939ba49`; ürün kodu o günden beri değişmedi). Mobil testler bu oturumda koşulmadı.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-010 (bu PR ile). Seçenek A; B yok.
- **Bekleyen kurucu işleri:**
  - Bu PR'ın birleşmesi.
  - K5b çerçeveleri D12–D15 ve D17'nin onayı (`docs/flutter/ekranlar/d/D11-D17-taslak.png`); S1 bundan önce başlamaz.
  - Telefonda K4 uygulamasının yeni köprüyle açıldığına bakmak (A43) ve A44 kararı.
  - Codex'te onaylayıcıyı kullanıcıya çevirmek; `main` için dal koruması (plan izin veriyorsa).
  - Makinede işveren verisi olup olmadığının doğrulanması (K-024 şart 2).
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş; Codex de onu kullanır. CI yok.
- **Dersler (bugün):**
  - Yavaşlığın kaynağı süreçti: dört satırlık iş için dokuz onaylı plan, her belgeye iki tur. Düşük riskli işte en küçük süreci seç.
  - Güvenlik planında denetçinin iki turdaki bulguları doğruydu; plan yazmadan önce "kural silinirse ne olur" ve "denetim gerçek kafeste mi" sorularını kendin sor.
  - Tablo hücresindeki `\|` kaçışı komutu bozar; komutları borusuz yaz ve kendin sına.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra:
  1. Bu PR birleştiyse S1 ve S3 planlarını ve issue'larını yaz (tek PR); `mobile/lib` veri katmanını ve #8 dosyalarını okuyarak dosya listelerini ayır.
  2. Kurucuya `/fos-is <S1 no>` satırını ver; Codex için klonu hazırla ve başlatma satırını ver.
  3. K-016 ve P6 ölçümünü #10 ve #18'e yaz (denetçinin `DEVIR/27K` düzeltme notlarıyla).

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
