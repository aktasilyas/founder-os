# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Anlık görüntü:** `main@f2d695b`, 2 Aralık 2026 ~20:15 (UTC+3). Yazan: Claude CTO (`/fos-cto`, kurucunun iletisiyle başlayan tur). Bu bir anlık görüntüdür. Yeni oturum canlı `main`'i, #6'yı ve issue'ları okur.
- **Ana kopya:** `main`'de, `f2d695b`. İzlenmeyen dört klasör var: `.agents/skills/fos-cto/`, `.codex/`, `reports/`, `research_notes/` (bu oturum açmadı; dokunulmadı).
- **Organizasyon:**
  - Yürürlükte: K-047/Y-028, K-048/Y-029, K-049/Y-030, K-050/Y-031, K-051/Y-032 ve **K-052/Y-033 (Kapılı Hat geçişi; PR #245, `c741704`)**. Pilot ölçümü 13 Aralık. #6'da Y-030 ya da Y-031 dur kaydı görülmedi; her adımdan önce yeniden bakılır.
  - Y-033 özeti: GP-01–GP-11 ve GP-12a için. GitHub koşucusunda `ci` koşusu bağımsız test koşusu sayılır (GP-08'e dek). `.github/**` değiştiren PR'ları ve GP paket PR'larını yalnız kurucu birleştirir. Derleme ve test yalnız GitHub koşucusunda; mimarın yerel kopyasında test koşusu aranmaz. Tam metin `YETKILER.md`; kabul farkları `plans/2026-12-02-gp-kabul-farklari.md`.
  - MOCK-FIRST (#6 yorum 7307181029) geçerli.
- **2 Aralık'ta birleşenler:**
  - Rapor PR #242 (`8127f92`; öneri, karar değil). Yönetim: PR #245 GP-00 (`c741704`), PR #254 KT-1 planı ve Y-034 (`87933d2`).
  - GP-02 #244: köprü .NET CI (PR #246, `a23c414`). KT-1 #253: kırılgan `EventHubTests` düzeltmesi (PR #255, `2dba5fe`). GP-03 #252: mobil Flutter CI (PR #258, `f2d695b`).
  - #243, #244, #252 ve #253 kapalı. #244 ve #252 `risk:yuksek` olduğundan etiketleri `durum:uygulama` kaldı; `durum:bitti` mimarın yetkisinde değil.
- **CI (`.github/workflows/ci.yml`):** beş iş: `ci-kopru` (Linux), `ci-kopru-windows`, `ci-mobil` (Linux, altın dışı), `ci-mobil-altin` (Windows, `test/goldens/`), `sayim`. Taban (`.github/kapi/taban.json`): köprü Linux 1.245, köprü Windows 1.248, mobil 2.349, altın 47. Koşu başına yaklaşık 10 Windows dakikası.
- **Son test:** `main@f2d695b` üzerinde `ci` koşusu 46913045938 beş işte yeşil: köprü Linux 1.245 (3 atlanan), köprü Windows 1.248, mobil 2.349, altın 47 (mobil toplam 2.396).
- **GP-11 (bekleyen teslimler; sürüyor).** Üç PR'ın `ci` koşusu `main@f2d695b` ile birleşim bağlamında yeşil; dal uçları değişmedi. **Denetçi 2 Aralık 16:46Z'de üçünde de kabul vermedi.** Ortak açık (kabul farkı 2): dallar `main`'in gerisinde; birleştirmeden önce taban güncellemesi ve yeni uçta `ci` koşusu gerekir. Her PR bir kez, kendi birleştirmesinden hemen önce güncellenir.
  - C4 #222, PR #231, uç `342e761`, koşu 46913426937: denetçi statik ACCEPT'i korunuyor; açık olan yalnız taban güncellemesi (47 commit geride). Dal platform kuyruğunda; sahibi Codex CTO.
  - MC-1b #236, PR #240, uç `4d91b2f`, koşu 46913729304 (mobil 2.353 + 47): **NEEDS_EVIDENCE.** Plan Kabul (c) mutasyonu (yineleme süzgeci kalkınca F3 kırmızı) koşulmadı; 26 commit geride.
  - YEDEK-T1 #201, PR #230, uç `5e68f13`, koşu 46913823488 (mobil 2.451 + 47): **NEEDS_EVIDENCE.** Plan R3 Kabul'deki (a)–(k) mutasyonları koşulmadı (1 Aralık'taki M1–M6 başka mutantlar); salt okunur açılış sapmasının teyidi ve APK'nın ürün girdisi bağı isteniyor; 34 commit geride. Toplanan statik kanıt: APK `1c4f466`'da derlendi; `mobile/lib`, `pubspec.yaml`, `pubspec.lock` ve `mobile/android` ağaçları `5e68f13` ile aynı. #201'de düzeltme turu kalmadı.
  - **Kurucu kararı bekliyor:** eksik mutasyonları kim, nerede koşar. Kabul farkı 1 yerel test koşusunu kapatıyor; tek izinli ortam GitHub koşucusu. Bu, mutasyonlu ürün kodunun birleştirilmeyen bir deneme dalına itilmesini ister; mimarın depoda ürün kodu yazması verilmeyen yetkiler listesindedir ve Y-033(2) GP-11 için yürütücü adlandırmıyor.
  - Denetçiyle en çok iki tur; yanıt, kanıt tamamlanınca PR başına tek kayıtla verilir. PR'lardaki 2 Aralık düzeltme yorumları yanıt turu değildir.
  - İki mobil PR birleşince mobil sayı yaklaşık 2.455 olur; `taban.json` 2.349'da kalır. Yükseltme `.github/**` değişikliğidir.
- **Açık CI riskleri:**
  - Altın işinde geçici saat dilimi köprüsü (`Turkey Standard Time`); kaldırma işi KT-2 #263 (`durum:taslak`). Köprüyü kaldırmak `.github/**` değiştirir; Y-033 bunu yalnız GP paketlerinde verir, plan yazılırken kurucuya tek karar.
  - Köprü test yarışı `JobWorkerFeatureLoopTests.cs:717` (Linux'ta bir kez; #6'da platform kuyruğuna bulgu). Bu yüzden kırmızı dönen ana koşu yeşil sayılmaz.
  - `sayim` özetindeki "Taban SHA" alanı yeniden açılan eski PR'da bayat değer gösterebiliyor (#6'da bulgu); taban birleşim commit'inin ebeveynlerinden doğrulanır.
  - CI kendi `.github/` dosyalarını henüz korumuyor (GP-04, GP-05).
- **Bu oturumda doğrulanmayan, 2 Aralık ~06:50 kaydından taşınan:** F0-4a #221 (PR #228, `79b23e1`; bağımsız .NET koşusu eksikti); F0-6a #223 (PR #234, `49fa304`; denetçi CHALLENGE, Cloud tetiği bekliyordu); CTO-BOOT #239; karar kartı #219 (önerim A, kurucuda); `allowBackup` notu (#6); F0-2b/A54 (#16) ve #99 BLOCKED.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028, Y-029, Y-030, Y-031, Y-032, Y-033. Y-034 bitti (KT-1 birleşti). Y-025 yürürlükte değil. Kaynak her zaman `main`'deki `YETKILER.md`.
- **Y-020:** açık gözetim penceresi yok; uygulayıcı başlatma ve birleştirme yalnız kurucunun iletisiyle başlayan turda.
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve sentetik projeyle çalışır. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı; gözetimsiz bulut da kapalı (Y-033(5)).
- **Kapasite:** aktif yazan ve çalışan süreç yok. Üç uygulayıcı oturumu (GP-02, KT-1, GP-03) işini bitirdi; arşivlenmedi.
- **Gerçek entegrasyon bağımlılıkları (açık):** Drift v5 APK cihazda denenmedi; GO kapısı yalnız sentetik veriyle sınandı; telefon ile köprü arasında canlı akış ölçülmedi; yedek ve geri yükleme cihazda koşulmadı.
- **Worktree'ler (2 Aralık ~18:45, `git worktree list`):** 32 worktree var. Dokunulmayanlar: `sprint1` (birleşmemiş commit) ve `pensive-bhabha-b9cbb9`. Açık işe ait: `fervent-mahavira-68e640` (#236), `friendly-robinson-455ac8` (#201), bu PR'ın worktree'si `devir-gp03-gp11`. Kalanlar birleşmiş ya da kapanmış işlere aittir; yerel değişiklik denetimiyle kaldırılabilir (GP-10 kapsamı).
- **Sıradaki:** (1) GP-11: kurucunun mutasyon yürütücüsü kararı; sonra eksik mutasyonlar, denetçiye PR başına tek yanıt, taban güncellemesi ve birleştirme sırası. Yakalanmayan bir mutant çıkarsa #201'de düzeltme turu yok, kurucuya tek kart. (2) Paket sırası (kabul farkları): GP-01 (kurucu), GP-04, GP-05. (3) KT-2 #263 planı ve yetki sorusu. (4) Y-031 ilk dört teslim ölçümü ve 13 Aralık değerlendirmesi.
- **Yeni oturumun ilk görevi:** `/fos-cto`, ardından "Sıradaki".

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
