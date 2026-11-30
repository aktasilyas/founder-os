# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 1 Aralık 2026, ~02:55 (UTC+3). Yazan: Mimar · zamanlanmış koordinasyon görevi (KOORD-1, Y-005; yalnız GitHub kayıtlarından, yerel makine görülmedi).
- **origin/main:** `a88aa5f`. 30 Kasım 23:30 kaydından sonra birleşenler: K-048 yönetim PR'ı #168 (`13cd7fb`, kurucu), YEDEK-2 planı #170 (`33fc292`, Y-008), B1 ve A3b planları #172 (`121f690`, Y-008), A4 #174 (`a88aa5f`, Y-019).
- **Organizasyon:**
  - K-047 ve Y-028 yürürlükte, pilot 13 Aralık'a dek.
  - K-048 ve Y-029 `main`'de ve yürürlükte (iki kuyruk ve AUTONOMY-READY; `docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md`). Kuyruk kayıtları #6'da.
  - Pilot ara ölçümü (Codex CTO, #6 yorum 7290982310): ilk teslim kabulü 2/5, %80 hedefinin altında; bir çift oturum olayı. Kapasite artışına dayanak değil.
- **Alpha (Claude kuyruğu):**
  - #157 A4: bitti. PR #174 Y-019 ile birleşti (`a88aa5f`, uç `86e4390`); aynı SHA'da mimar ACCEPT (yorum 7291833126), denetçi ACCEPT (7291909738), Codex CTO karşı kontrolü (7292301084).
  - #173 A3b: `durum:onayli`, plan blob `36e8533`. Y-020 grubu #173 → #171, kurucu 00:33'te yeniden başlattı; gözetim bitişi 02:30 (UTC+3, 1 Aralık; #173 yorum 7292771435). Uygulama bitti: taslak PR #182, uç `e70facf`, tek commit, 8 dosya plan kapsamında; mimar ACCEPT, kendi kopyasında 1759/1759 ve önce-kırmızı 7 test (PR #182 yorum 7293025611); Codex CTO statik karşı kontrolü NEEDS_EVIDENCE (7292997067; istenen taban ve kırmızı koşu satırları mimar yorumunda). **Bekleyen:** aynı SHA'da denetçi ACCEPT'i ve Codex CTO kapanışı.
  - #171 B1: `durum:onayli`, plan blob `d4dfb8b` (R2, denetçi ACCEPT 7292179639); A3b'den sonra, aynı grupta.
- **Platform (Codex kuyruğu):**
  - #169 YEDEK-2: PR #175, uç `0715c93`. Mimar ACCEPT ve Windows 1227/1227 (yorum 7292311439), Codex CTO matrisi (7292856784). **Bekleyen:** aynı SHA'da denetçi kararı (istenen son tarih 1 Aralık 09:30 TRT); sonra Y-027 şart 6 ile birleştirme, gözetimli turda.
  - Plan PR'ları denetçide: SAĞLAYICI-1 #177 (issue #176; mimarın statik okuması 7292515777), AKIŞ-1 #180 (#178), DOĞRULAMA-2 #181 (#179). Üçü de `durum:taslak`, tek belge.
  - F0-2b/A54 canlı adımı BLOCKED (temiz ortam ve ayrı kurucu kararı; kart #6 yorum 7290597966). DURAN-1a bloklu.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028, Y-029. Y-025 yürürlükte değil (PR #99, `main` ile çakışıyor).
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve yalnız sentetik projeyle çalışır. N1, B2, B4 ve A54 açık. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı.
- **Bulgular:** telefonda yedek yok; A2'nin Drift v3 APK'sını kurmak ayrı karardır. Kararsız test adayı A57 izleniyor. A3'ten ertelenen `capture_sheet.dart` geç-kapanma kalıbı A3b'nin konusu.
- **Worktree'ler (30 Kasım 23:30 kaydı; bu oturumda doğrulanmadı):** `sprint1` birleşmemiş bir commit, dokunulmadı; `pensive-bhabha-b9cbb9` durdurulmuş ikinci R1 oturumu, commit'siz değişiklik var, kurucu elle arşivleyebilir; birleşmiş işlerin worktree'leri (`cto-review-167`, `unruffled-torvalds-a9f147`, `cto-alpha-plans`, `cto-devir3`, `ecstatic-nash-88fe4a`, `cto-k048`) silinebilir.
- **Çalışan süreç:** GitHub kaydına göre yok. Y-020 grubunun (#173 → #171) gözetimi 02:30'da bitti; A3b oturumu teslim etti, B1 başlamadı (02:50'de #171'de yorum ve `is/171` dalı yok). B1 için kurucunun yeni grup iletisi gerekir.
- **Sıradaki:**
  1. A3b PR #182 (`e70facf`): aynı SHA'da denetçi ACCEPT'i ve Codex CTO kapanışı gelince Y-019 (gözetimli turda). Ardından B1, yeni grup kaydıyla.
  2. YEDEK-2 #175: denetçi kararı gelince Y-027 şart 6 (kurucu gözetiminde).
  3. Platform plan PR'ları #177, #180, #181: plan kabulü denetçide; teslimde Windows denetimi ayrı kopyada.
  4. `ROADMAP.md` Alpha satırı A3b ve B1 kapanınca güncellenir.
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
