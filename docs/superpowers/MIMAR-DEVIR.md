# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Anlık görüntü:** `main@9b73bf9`, 2 Aralık 2026 ~06:50 (UTC+3). Yazan: Claude CTO, zamanlanmış koordinasyon çalışması (KOORD-1, Y-005; yalnız GitHub'dan okunan durum). Bu bir anlık görüntüdür. Yeni oturum canlı `main`'i, #6'yı ve issue'ları okur.
- **Bu çalışmanın göremediği:** kurucunun bilgisayarındaki worktree'ler ve izlenmeyen klasörler. Aşağıdaki "Worktree'ler" satırı 1 Aralık ~21:10 kaydından taşındı ve doğrulanmadı.
- **Organizasyon:**
  - Yürürlükte: K-047/Y-028, K-048/Y-029, K-049/Y-030, **K-050/Y-031** (PR #232, `68dbedf`) ve **K-051/Y-032** (PR #235, `ccf9926`). Pilot ölçümü 13 Aralık. #6'da Y-030 ya da Y-031 dur kaydı yok (son bakış: #6 yorum 7326841093); her adımdan önce yeniden bakılır.
  - Y-031 özeti: her CTO kendi departmanının yazmadığı uygulayıcı teslimini aynı uçta bağımsız doğrular, birleştirir ve kapatır. Kritik sınıfta denetçi ACCEPT'i ve bağımsız koşu sürer. Plan yazarı kendi planını birleştirmez. Tam metin `YETKILER.md`.
  - MOCK-FIRST (#6 yorum 7307181029) geçerli. Sprint kapanışı 5 Aralık 18:00 (UTC+3).
  - Denetçi yönü (#6 yorum 7326969332; öneri, yetki değil): yeni yönetim turu açılmaz; planlar iki sprintlik paketle, durum kaydı #6 ve issue'da.
- **1 Aralık 21:10'dan sonra birleşenler:**
  - Planlar: #224 (platform Sprint 2, `ca3d8d3`), #227 MC-1a (`bac775a`), #220 YEDEK-T1 R2 (`a6f42ad`), #233 YEDEK-T1 R3 (`24ca390`), #237 MC-1b (`9444166`), #238 F0-6a R1 (`9b73bf9`). Devir PR #225 (`79e101d`).
  - Teslimler: F0-5a #208 (PR #226, `f5e714b`) ve MC-1a #202 (PR #229, `5cd423c`); ikisi `durum:bitti` ile kapandı.
- **Son test (mimar kopyası, PR uçlarında):** #230 `5e68f13` üzerinde `flutter test` 2498/2498; #240 `4d91b2f` üzerinde 2400/2400. `main@9b73bf9` için ayrı koşu kaydı yok.
- **Ürün ve telefon kuyruğu (Claude CTO):**
  - YEDEK-T1 #201, taslak PR #230, uç `5e68f13`, plan blob `6957ad2` (R3). İki düzeltme turu kullanıldı. CTO koşusu ve altı mutasyon tamam (PR #230 yorum 7328223231). **Bekleyen: denetçinin aynı uçta ACCEPT'i** (kritik sınıf: veri bütünlüğü); talep son tarihi 2 Aralık 12:00.
  - MC-1b #236, taslak PR #240, uç `4d91b2f`, plan blob `d6635b4`. CTO koşusu ve üç mutasyon tamam (PR #240 yorum 7327331878). **Bekleyen: denetçinin aynı uçta ACCEPT'i**; son tarih 2 Aralık 12:00.
  - İki ACCEPT'ten sonra: taslaktan çıkarma, Y-031 ile birleştirme ve kapanış (kurucunun iletisiyle başlayan turda). Uç değişirse koşu ve kabul geçersizdir.
  - Karar kartı #219 (fikir GO kapısında ajan dosyası kanıtı): önerim A. Kurucuda.
  - Açık not (#6): telefon manifestinde `allowBackup` yazılı değil; varsayılanın bulut yedeğine etkisi doğrulanmadı.
  - Yol haritası PR #241 (bu commit'i de taşır); yazan birleştirmez.
- **Platform kuyruğu (Codex CTO):**
  - F0-4a #221, taslak PR #228, uç `79b23e1`: denetçi statik ACCEPT (yalnız ölçüm raporu). Bağımsız .NET koşusu eksik.
  - C4 #222, taslak PR #231, uç `342e761`: denetçi statik ACCEPT. Bağımsız .NET koşusu eksik.
  - F0-6a #223, taslak PR #234, uç `49fa304`: denetçi CHALLENGE (test filtresi sıfır test eşledi). R1 planı birleşti (#238). Bekleyen: kurucunun Y-027 Cloud tetiği (#223 yorum 7326762196).
  - CTO-BOOT #239 (`durum:taslak`, `risk:yuksek`): Codex CTO için sürümlü rol girişi ve kabul provası önerisi. Ürün tarafı görüşü aynı issue'da.
  - F0-2b/A54 (#16) ve #99 BLOCKED.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028, Y-029, Y-030, Y-031, Y-032. Y-025 yürürlükte değil. Kaynak her zaman `main`'deki `YETKILER.md`.
- **Y-020:** #201 ve #236 iş grubunun gözetim penceresi 1 Aralık 23:48Z'de (2 Aralık 02:48 UTC+3) bitti (#201 yorum 7326832812). Açık pencere yok; uygulayıcı başlatma ve birleştirme yalnız kurucunun iletisiyle başlayan turda.
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve sentetik projeyle çalışır. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı.
- **Kapasite:** yazan en çok 2, bağlam en çok 6. GitHub'da 1 Aralık 22:42Z'den sonra commit ya da yorum yok.
- **Gerçek entegrasyon bağımlılıkları (açık):** Drift v5 APK cihazda denenmedi; GO kapısı yalnız sentetik veriyle sınandı; telefon ile köprü arasında canlı akış ölçülmedi; yedek ve geri yükleme cihazda koşulmadı.
- **Worktree'ler (doğrulanmadı):** `sprint1` (birleşmemiş commit) ve `pensive-bhabha-b9cbb9` dokunulmaz. Birleşmiş işlere ait olanlar yerel değişiklik denetimiyle kaldırılabilir. #201 ve #236 worktree'leri PR'lar birleşene dek kalır.
- **Sıradaki:** (1) #230 ve #240'ta denetçi sonucunu okumak; CHALLENGE gelirse #201'de üçüncü tur yok, kurucuya tek kart; (2) ACCEPT'lerle birleştirme ve kapanış; (3) Sprint 3'ün ilk bağımsız işini 5 Aralık 18:00'den önce READY ya da gerekçeli BLOCKED kaydetmek (#6 yorum 7326338397; DC-1 ve C4-T adayları); (4) #6'da tek tablo kuyruk kaydı; (5) Y-031 ilk dört teslim ölçümü ve sprint sonu raporu.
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
