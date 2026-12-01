# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 1 Aralık 2026, ~09:45 (UTC+3). Yazan: Mimar · zamanlanmış koordinasyon görevi (KOORD-1, Y-005; yalnız GitHub kayıtlarından, yerel makine görülmedi).
- **origin/main:** `6e2ceb8`. 30 Kasım 23:30 kaydından sonra birleşenler: K-048 yönetim PR'ı #168 (`13cd7fb`, kurucu), YEDEK-2 planı #170 (`33fc292`), B1 ve A3b planları #172 (`121f690`), A4 #174 (`a88aa5f`, Y-019), YEDEK-2 #175 (`b4cb217`, Y-008), platform planları #177 (`8178025`), #181 (`aae0a6d`), #180 (`6e2ceb8`).
- **Organizasyon:**
  - K-047 ve Y-028 yürürlükte, pilot 13 Aralık'a dek.
  - K-048 ve Y-029 `main`'de ve yürürlükte (iki kuyruk ve AUTONOMY-READY; `docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md`). Kuyruk kayıtları #6'da.
  - Pilot ara ölçümü (Codex CTO, #6 yorum 7290982310): ilk teslim kabulü 2/5, %80 hedefinin altında; bir çift oturum olayı. Kapasite artışına dayanak değil.
- **Claude kuyruğu (ürün ve telefon):**
  - #157 A4: bitti. PR #174 (`a88aa5f`, uç `86e4390`); aynı SHA'da mimar ACCEPT (7291833126), denetçi ACCEPT (7291909738), Codex CTO karşı kontrolü (7292301084). Alpha'nın sentetik adaylık akışı bununla `main`'de; AUTONOMY-READY ya da ticari GO değildir.
  - #173 A3b (bakım işi): PR #182 açık, uç `e70facf`. Aynı SHA'da mimar ACCEPT (7293025611; kendi kopyasında 1759/1759, önce-kırmızı 7 test) ve denetçi ACCEPT (7303071927). **Bekleyen:** Codex CTO'nun NEEDS_EVIDENCE (7292997067) kapanışı ve gözetimli turda Y-019 birleştirmesi.
  - #171 B1 (Beta'nın ilk işi): `durum:onayli`, plan blob `d4dfb8b`; başlamadı. Kurucunun yeni Y-020 grup iletisini bekler; 02:30 gözetimi bitti.
- **Platform kuyruğu (Codex):**
  - #169 YEDEK-2: PR #175 birleşti (`b4cb217`, uç `0715c93`); mimar ACCEPT ve Windows 1227/1227 (7292311439), Codex CTO matrisi (7292856784), denetçi ACCEPT (7303065786). Issue hâlâ açık ve `durum:onayli`; kapanış kaydı bekliyor. Canlı yedek ya da geri yükleme izni değildir.
  - Planları `main`'de, issue'ları `durum:taslak`: SAĞLAYICI-1 #176, DOĞRULAMA-2 #179, AKIŞ-1 #178. Hazır geçişi Codex CTO'da; Codex Cloud görevini kurucu sırayla, tek tek başlatır.
  - F0-2b/A54 canlı adımı BLOCKED (temiz ortam ve ayrı kurucu kararı; kart #6 yorum 7290597966). DURAN-1a bloklu.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028, Y-029. Y-025 yürürlükte değil (PR #99, `main` ile çakışıyor).
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve yalnız sentetik projeyle çalışır. N1, B2, B4 ve A54 açık; A54 için yalnız salt okunur envanter kaydı var, canlı güvenlik kanıtı yok. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı.
- **Bulgular:** telefonda yedek yok; A2'nin Drift v3 APK'sını kurmak ayrı karardır. Kararsız test adayı A57 izleniyor.
- **Gözetim kaydı (#173):** kurucu 00:31'de gözetimi bitirdi (7292498886), 00:33'te 02:30'a dek yeniden başlattı (7292771435). Kayıtlar mimar beyanıdır; denetçi gerçek gözetimin ayrıca teyidini istiyor (PR #183 yorum 7303085362).
- **Worktree'ler ve süreçler (30 Kasım 23:30 kaydı; teyitsiz):** `sprint1` birleşmemiş bir commit; `pensive-bhabha-b9cbb9` durdurulmuş oturum, commit'siz değişiklik; birleşmiş işlerin worktree'leri silinebilir. Çalışan uygulayıcı oturumu GitHub kaydında görünmüyor; yerelde doğrulanmalı.
- **Sıradaki (gözetimli kurucu turunda):**
  1. Gözetim teyidi; A3b PR #182 Y-019 ile kapanış (Codex CTO kapanışı gelince); #169 kapanış kaydı.
  2. B1 #171 için kurucunun yeni grup iletisi.
  3. Platform: #176, #179, #178 hazır geçişi ve kurucu tetiği; teslimde Windows denetimi ayrı kopyada.
- **Yeni oturumun ilk görevi:** `/fos-cto`, ardından "Sıradaki" maddesi.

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
