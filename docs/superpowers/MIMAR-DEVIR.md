# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Anlık görüntü:** `main@aecd2dd`, 1 Aralık 2026 ~13:55 (UTC+3). Yazan: Claude CTO (`/fos-cto`). Bu bir anlık görüntüdür. Yeni oturum canlı `main`'i, #6'yı ve issue'ları okur. Sonraki küçük değişiklikler PR turuyla değil, #6'daki kuyruk kayıtlarıyla izlenir. Eski #183'ün yerini alır.
- **Ana kopya:** `main`'de ve temiz.
- **Organizasyon:**
  - Yürürlükte: K-047/Y-028, K-048/Y-029 ve K-049/Y-030 (risk bazlı karşılıklı denetim; pilot 13 Aralık'a dek).
  - #6'da "Y-030 dur" kaydı yok. Her Y-030 adımından önce yeniden bakılır.
  - MOCK-FIRST (#6 yorum 7307181029): mock gerçek entegrasyon, gerçek kanıt, ticari GO ya da P0 kabulü sayılmaz.
- **Bugün birleşenler:**
  - B1 #171 (PR #186)
  - DOĞRULAMA-2 #179 (PR #189)
  - AKIŞ-1 #178 (PR #194)
  - SAĞLAYICI-2 #184 (PR #195, `2bac13d`; Windows 1247/1247)
  - B2 #190 (PR #198, `f0477ca`; birleştiren kurucu)
  - DURDURMA-1 #197: plan PR #199 Y-008 ile; teslim PR #205, `aecd2dd`, Y-019 ile; Windows 1248/1248
- **Ürün ve telefon kuyruğu (Claude CTO):**
  - Y-020 grubu #190 + #192: gözetim bitişi 18:44 (UTC+3). Sonradan iş eklenmez; bitişte yeni adım atılmaz.
  - B3 #192 REVIEW: PR #200, uç `8afa34f`.
    - Mimar ACCEPT'i bağımsız mutasyonla verildi (2337/2337).
    - Bekleyenler: Codex CTO'nun matris teyidi ve denetçinin aynı SHA ACCEPT'i (talep #6 yorum 7308485586).
    - Sonra Y-019 ile birleşir. 18:44'ten sonra birleştirme kurucunun iletisiyle başlayan turda yapılır.
  - Sprint-2 adayları: #201–#204, hepsi TASLAK. İlk bağımsız dilim #203 DUR-T1a (yalnız ölçüm testi); planı bu sprintte yazılır.
- **Platform kuyruğu (Codex CTO):**
  - Codex yazan yeri boş.
  - Sprint-2 adayları (F0-5, F0-4, C4 üretici, F0-6 matrisi) TASLAK.
  - F0-2b/A54 kartı bugün kurucuya gidecek. Sahibi Codex CTO.
- **Program:** AUTONOMY-READY ortak programı PR #206, R1 (`12c959e`). Sıradakiler: Codex CTO'nun karşı kabulü, sonra aynı SHA'da denetçinin nihai incelemesi.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028, Y-029, Y-030. Y-025 yürürlükte değil (#99 bloklu).
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve sentetik projeyle çalışır. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı; F0-2b BLOCKED.
- **Kapasite:** yazan en çok 2, bağlam en çok 6. Şu an aktif yazan yok; B3 oturumu teslim etti.
- **Gerçek entegrasyon bağımlılıkları (açık):**
  - Drift v5 APK cihazda denenmedi.
  - GO kapısı yalnız sentetik veriyle sınandı.
  - Telefon ile köprü arasında canlı akış ölçülmedi.
- **Worktree'ler** (son gözlem: anlık görüntü saati):
  - Açık işe ait: `cto-program` (#206), `cto-devir` (bu PR), `cto-review-200`, `heuristic-goldberg-b3f4b1` (B3 uygulayıcısı).
  - Birleşmiş işlere ait; yerel değişiklik denetimiyle kaldırılabilir: `190-beta-b2-3bd513`, `cto-alpha-plans`, `cto-b1`, `cto-b2`, `cto-b3`, `cto-devir3`, `cto-k048`, `cto-review-175`, `cto-review-187`, `cto-review-205`, `cto-yedek2`, `ecstatic-nash-88fe4a`, `is-171-beta-b1-f6c4d8`, `unruffled-torvalds-a9f147`.
  - Dokunulmayanlar: `sprint1` (birleşmemiş commit) ve `pensive-bhabha-b9cbb9` (commit'siz deneme; kurucu elle arşivleyebilir).
- **Sıradaki:**
  1. B3 kabulleri gelince Y-019 ile birleştirmek.
  2. DUR-T1a planı ve issue onay bağı.
  3. #206'yı karşı kabule taşımak.
  4. Sprint sonu raporu: mock ile gerçek kanıt ayrımı, müdahale sayaçları, ilk kabul, açık kapılar.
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
