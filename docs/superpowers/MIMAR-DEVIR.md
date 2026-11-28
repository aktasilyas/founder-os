# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 28 Kasım 2026, ~14:20 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `b958e7c` (PR #53, S7 R1). Bu blok ayrı bir belge PR'ı ile gelir.
- **Yön:** K-024 (ürün hızı), K-027 (hazır varlık satışı gelir modeli adayı), K-028 (önce hazır çözüm; yeni yetenek planında "Hazır seçenekler" bölümü).
- **SPRINT-1 (#28): kurucu kabul etti (K-029, 28 Kasım ~14:30), ilk gününde.** Hepsi `main`'de:
  - S1 #30, S2 #37, S3 #31, S4 #38: K5 telefon ekranları ve A38 kusurları.
  - S5 #44: telefonda kabul koşusu, iki kez (raporlar PR #45, #49). T2'de zincir uçtan uca yürüdü: altı iş kendiliğinden birleşti, 16 satırın 15'i tam.
  - S6 #46 (PR #48): K1 rol metni (silme yerine üzerine yazma), K2 "değişiklik yok" yolunda dalda kalma, K3 takılı projede yol haritası.
  - S7 #50 (PR #52, R1 PR #53): K4 görev tanımının belge sınırı (`TaskDocument`), K5 yol haritasında yürütme sırası, geliştirici rolünde üzerine yazma kuralının daraltılması.
  - Kısa doğrulama T3 (#44) yapılmadan kabul edildi; K5'in telefonda görünmesi ilk gerçek kullanımda görülecek. **Sırada:** sprint sonrası sıra kararı (karar kartı issue'su; kurucu dönünce).
- **Telefonda hiç oluşmayanlar (testle kapalı, cihaz kanıtı açık):** kalite eşiği kapısı (liste satır 17); düşen geliştirmeden sonra "Yeniden dene" (K2). A38 madde 1 (ilk açılışta boş ekran) iki koşuda da görülmedi: olaylar en geç 2 sn'de geldi.
- **F0-5 girdileri (bu sprintte yapılmadı):** görev tanımında `## Kabul ölçütleri` zorunluluğu; plan ayrıştırıcısının giriş cümlesini `mimari.md`'ye katması ve çit içindeki başlığı bölme noktası sayması; inceleme ayrıştırıcısının çit içindeki "Hüküm:" satırını sayması; "geliştirici anlamlı bir testi boşaltır, iş birleşmemeli" ihlal senaryosu. Açık tasarım sorusu: geliştiricinin düzeltemediği durum `failed` yerine karar kapısına mı gelmeli.
- **Akış (K-026, Y-011):** uygulayıcı oturumunu CTO başlatır, yalnız kurucunun kendi iletisiyle başlayan turda; `model` açıkça verilir (varsayılan Opus 5.5, küçük işte Sonnet 5.5; yalnız CTO Fable). Köprü, gerçek koşu ve cihaz içeren işi (S5 gibi) Y-011 hariç tutar: kurucu `/fos-is <no>` ile başlatır ve o oturuma "başındayım, başla" yazar; oturum telefona girdi göndermez, karar uçlarını çağırmaz.
- **Sınıf dışı küçük düzeltme kalıbı (işledi):** plan PR'ı dar bir yetki satırı taşır (Y-013, Y-014); kurucunun birleştirmesi onaydır; teslimde denetçiye PR'da inceleme talebi açılır.
- **Denetçi:** `REUSE-FIRST / CTO-T1` kapandı (tur 2 ACCEPT). `S6/ROL-T1` PARTIAL_ACCEPT, bulgusu S7 Görev 3 ile kapandı. `S7/T1` PARTIAL_ACCEPT (iki sınır açığı; mimar kabulünde kaçmıştı), R1 ile kapandı; `S7/T2` ACCEPT. Ders: denetçinin karşı örneklerini kodda tek tek izle; "testler var" yetmez.
- **4 Aralık'ta kurucuya gelecek kararlar:** (1) F0-2b (#16): hazır sandbox ile yalın WSL2 dağıtımının aynı B2/B4 negatif testleriyle karşılaştırması (PoC-B). (2) K-022 Codex pilotu; öneri: izole ortam olmadan yazma işi yok. (3) **Ticari koşullar:** aboneliğin CLI ile iç kullanımı ile üçüncü tarafa ürün ya da hizmet sunma ayrımı K-027'yi etkiler; sağlayıcıdan teyit gerekir; o güne dek varsayım yalnız iç kullanım, ücretli yedek kapalı. (4) Sprint sonrası sıra: F0-3, F0-4 (kimlik: hazır çözüm önce), F0-5, K6. (5) PoC-A (salt okunur inceleme karşılaştırması) yalnız kurucu açıkça isterse.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık.
- **Worktree'ler:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD), CTO belge worktree'leri (`cto-s2-s4`, `cto-k027`, `cto-y012`, `cto-durum`, `cto-s6`, `cto-s7`; işleri birleşti), uygulayıcı oturumlarının worktree'leri (hepsi teslim etti). Ana kopya `main`'de ve temiz. Çalışan süreç yok; köprü kapalı.
- **Son test (mimarın koşusu):** köprü `dotnet test` 856/856 (`0bf13d0`; `main` ağacıyla aynı), mobil `flutter test` 1160/1160 (`3275fae`; mobil ağacı o günden beri değişmedi).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-010 (4 Aralık'a dek), Y-011. Y-014 PR #52 birleşince bitti; "Biten"e taşınmalı (`YETKILER.md` PR'ı, kurucu birleştirir).
- **Bekleyen kurucu işleri:**
  - Sprint sonrası sıra kararı (karar kartı); bu PR'ın birleştirilmesi.
  - #30, #31, #37, #38, #44, #46, #50 ve #24'ün kapatılması (`durum:bitti`).
  - `main` için dal koruması; makinede işveren verisi doğrulaması (K-024 şart 2).
  - Biten oturumların arşivlenmesi; eski worktree'lerin, iki Codex klonunun ve sentetik proje klasörlerinin (`s5-not-defteri`, `s5-not-defteri-2`) kaldırılması.
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş. CI yok.
- **Açık süreç işleri (mimarda):** zamanlanmış görevin çift yanıt düzeltmesi (#6 yorum 7228920270); 28 Kasım K-016 ölçümü (#10); Y-014'ün "Biten"e taşınması; #8'de madde 1 (S6) ve madde 7 (S4) kapandı notu.
- **Dersler (28 Kasım):**
  - Kabul koşusu en değerli denetimdi: 1160 test yeşilken zincir ilk işte takıldı (K1, eski bir bakım maddesi). Sprint planına bekleyen bakım listesini (#8) baştan al.
  - Paralel paketlerde ortak dosyayı tek pakete ver; dosya desenini açık yaz.
  - Uygulayanın "push edildi" sözünü `git ls-remote` ile doğrula.
  - Kullanım sınırı gece planını boşa çıkarır.
  - Plan tablosuna yazdığın her kuralın testini kabulde tek tek ara ("boş belge reddedilir" yazılıydı, uygulanmamıştı).
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: karar kartına kurucunun yanıtına bak; yanıta göre sıradaki planı yaz (öneri: F0-2b, önce PoC-B tasarımı; `risk:guvenlik`, denetçi turu ve kurucu onayı şart).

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
