# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 30 Kasım 2026, ~17:00 (UTC+3). Yazan: Claude CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `dc58df0` (K-047 ve Y-028 yürürlükte; PR #153'ü kurucu birleştirdi). Ana kopya `main`'de ve temiz.
- **Organizasyon (K-047, Y-028; pilot 13 Aralık'a dek):**
  - İki CTO eş düzey. Claude CTO: mimari, sözleşme, entegrasyon; seri atama kaydının tek yazıcısı. Codex CTO: paketleme, test matrisi, teslim koordinasyonu, karşı inceleme. Codex CTO yalnız kurucu tetikleyince yorum yazar.
  - En çok 6 etkin bağlam, 2 repo yazanı. Uygulayıcı kendi worktree'sinde sırayla yazan alt ajan kullanabilir.
  - Program: `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md`. Seri atama kaydı: #6 yorum 7280066128.
- **Alpha hazır kuyruğu:**
  - #150 TESLİM-1 (Codex): teslim PR #160'ta (uç `fb761b0`), mimar incelemesinde.
  - #154 A2 kanıt modeli → #155 A3 kanıt ekranı → #157 A4 doğrulama adaylığı (Claude Code, sırayla).
  - #156 YEDEK-1 (Codex, TESLİM-1'den sonra). #158 ARŞİV-1 (Claude Code, yedek iş).
  - Planlar PR #159'da (denetçi incelemesinde). Birleşince onay bağları doldurulur ve A2 uygulayıcısı Y-011 ile başlar.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028. Y-025 yürürlükte değil (PR #99).
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve yalnız sentetik projeyle çalışır. N1, B2, B4 ve A54 açık. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Bulgular:**
  - Telefonda yedek mekanizması yok. A2'nin Drift v3 APK'sını kurucunun telefonuna kurmak ayrı karardır ve yedek yolunu da içerir.
  - Köprüde `Schema.sql` v5'i tarif ediyor; YEDEK-1 düzeltir.
  - Kararsız test adayı A57 izleniyor.
- **Worktree'ler:**
  - `sprint1`: birleşmemiş bir commit; dokunulmadı.
  - `cto-sprint-pilot`: birleşti, silinebilir.
  - `cto-alpha-plans`: PR #159.
  - `cto-review-160`: inceleme kopyası.
  - `cto-devir3`: bu PR.
- **Sıradaki:**
  1. PR #160 kabulü. Denetçi ACCEPT verince Y-027 şart 6 ile birleştirilir; ardından YEDEK-1'in Codex istemi hazırlanır.
  2. PR #159 birleşince A2.
  3. A2 → A3 → A4 sırası. Alpha çıkışı A4'ün uçtan uca testidir.
- **Yeni oturumun ilk görevi:** `/fos-cto`. Açık PR'lara ve #6'daki kayda bakılır, "Sıradaki" maddesinden başlanır.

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
