# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 30 Kasım 2026, ~23:30 (UTC+3). Yazan: Claude CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `1d9ce8b`. TESLİM-1, A2, ARŞİV-1 ve YEDEK-1 birleşti. Ana kopya `main`'de ve temiz.
- **Organizasyon:**
  - K-047 ve Y-028 yürürlükte, pilot 13 Aralık'a dek.
  - K-048 ve Y-029 (iki kuyruk ve AUTONOMY-READY; ayrıntı `docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md`): yürürlükte olup olmadığını `origin/main`'deki `KARARLAR.md` K-048 ve `YETKILER.md` Y-029 satırından oku. Yoksa PR #168 kurucuda bekliyor ve Y-028 (b) eski hâliyle geçerli.
  - Denetçi kararı: #6 yorum 7289509246 (`DUAL-CTO-2/CODEX-T1` ADAPT).
- **Alpha:**
  - #155 A3: PR #167, uç `20c7afc` (R1).
    - `4fc0916` için yazılan ACCEPT'ler, Codex CTO CHALLENGE'ı (7289837697) üzerine geçersiz; R1 iki bulguyu düzeltti.
    - Codex CTO R1 karşı kontrolü ACCEPT: 7290550005. Bekleyen: mimarın `20c7afc` yeniden incelemesi (testleri kendi kopyasında) ve denetçinin aynı SHA ACCEPT'i.
  - #157 A4: A3 birleşince hazır.
- **Codex kuyruğu:** hazır iş yok. İlk adaylar YEDEK-2 teşhisi ve F0-2b karar kartı; ikisini de Codex CTO hazırlar. DURAN-1a bloklu.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028. Y-025 yürürlükte değil (PR #99).
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve yalnız sentetik projeyle çalışır. N1, B2, B4 ve A54 açık. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Bulgular:** telefonda yedek yok; A2'nin Drift v3 APK'sını kurmak ayrı karardır. Kararsız test adayı A57 izleniyor.
- **Worktree'ler:**
  - `sprint1`: birleşmemiş bir commit; dokunulmadı.
  - `cto-review-167`: A3 inceleme kopyası.
  - `cto-k048`: bu PR.
  - `unruffled-torvalds-a9f147`: A3 R1 uygulayıcısı (dal `r1/155` → `is/155-alpha-a3`).
  - `pensive-bhabha-b9cbb9`: yanlışlıkla açılan ikinci R1 oturumu; durduruldu, push yok, commit'siz deneme değişikliği var. Arşivleme uygulamada "canlı iş" hatasıyla başarısız; kurucu elle arşivleyebilir.
  - Birleşmiş dalların worktree'leri silinebilir: `cto-alpha-plans`, `cto-devir3`, `ecstatic-nash-88fe4a`.
- **Çalışan süreç:** yok.
- **Sıradaki:**
  1. A3 R1 (`20c7afc`) mimar yeniden incelemesi, denetçi ACCEPT'i, ardından birleşme (Y-019).
  2. A4 uygulayıcısı (Y-011).
  3. K-048 PR'ı (#168) R1: Codex CTO ve denetçinin aynı SHA cevabı, sonra kurucu.
  4. B1 planı.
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
