# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 1 Aralık 2026, ~13:00 (UTC+3). Yazan: Claude CTO (Code oturumu, `/fos-cto`). Eski #183 (zamanlanmış devir) yerine geçer.
- **origin/main:** `0f3a657` (B2 ve B3 planları kurucu birleştirmesiyle girdi). Ana kopya `main`'de ve temiz.
- **Organizasyon:**
  - K-047/Y-028, K-048/Y-029 ve **K-049/Y-030** (risk bazlı karşılıklı denetim, PR #188, `4c78804`) yürürlükte; pilot 13 Aralık'a dek. Rutin işte kabul öteki CTO'da; kritik işte (şema, GO kapısı, güvenlik, yönetim dosyası) denetçi ve kurucu kapısı aynen.
  - Kurucu yönü ve denetçi talimatı (#6 yorum 7307181029, **SPRINT / MOCK-FIRST**): iki CTO birbirinin uygulamasını beklemez; mock ve sentetik veri yalnız test ve deneydir, gerçek entegrasyon, gerçek kanıt, ticari GO ya da P0 kabulü sayılmaz; kırmızı entegrasyon testi mock ile gizlenmez.
  - #6'da "Y-030 dur" kaydı yok (her Y-030 adımından önce yeniden bak).
- **Bugün bitenler:** B1 #171 (PR #186, `6251343`), DOĞRULAMA-2 #179 (PR #189), AKIŞ-1 #178 (PR #194, `a61fc4a`; Y-030 rutin, Claude CTO bağımsız kabul). Alpha A2–A4 ve A3b daha önce bitti.
- **Ürün ve telefon kuyruğu (Claude CTO):**
  - **Y-020 iş grubu #190 + #192**, kurucu 12:44'te başlattı; **gözetim bitişi 18:44 (UTC+3)**, sonradan iş eklenmez. Bitişte yeni adım yok; yürüyen oturuma "dur".
  - **B2 #190** (kritik): `durum:uygulama`; uygulayıcı oturumu `beta-b2` (Y-011, worktree, dal `is/190-beta-b2`, taban `0f3a657`). Teslimde: mimar incelemesi ve kendi kopyasında test, Codex CTO matris karşı kontrolü, aynı SHA için denetçi ACCEPT'i, sonra Y-019.
  - **B3 #192** (kritik): plan `main`'de (blob `a3eabf8`); B2 `main`'e girince onay bağı yazılır ve B2'yi yazandan ayrı oturumla başlar. Matris N1–N13 ve P1.
- **Platform kuyruğu (Codex CTO):** SAĞLAYICI-2 #184 teslim PR #195 (`60c62fd`, `risk:orta`; denetçi statik ACCEPT) Claude CTO'nun Windows denetiminde. Sonrası Codex CTO'nun F0-3/5/6 kanıtları, F0-4/C4 sözleşme hazırlığı ve F0-2b/A54 karar kartı.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028, Y-029, Y-030. Y-025 yürürlükte değil (#99 bloklu).
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve sentetik projeyle. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Kapasite:** yazanlar en çok 2 (şu an `beta-b2` ve, #195 birleşene dek, #184 Codex görevi), bağlam en çok 6.
- **Gerçek entegrasyon bağımlılıkları (açık):** telefonun Drift v5 APK'sı cihazda denenmedi (kurulum ayrı karar); B2/B3 GO kapısı yalnız sentetik veriyle sınanır, gerçek müşteri kanıtı yok (ticari GO ve Gamma kurucu kararı); telefon ile köprü arasında canlı akış ölçümü yok (AKIŞ-1 süreç içi sentetik).
- **Worktree'ler:** `cto-b2`, `cto-b3`, `cto-devir` (bu PR), `cto-review-195`. Birleşmiş işlere ait olup kaldırılabilir: `cto-alpha-plans`, `cto-b1`, `cto-devir3`, `cto-k048`, `cto-review-175`, `cto-yedek2`, `ecstatic-nash-88fe4a`, `is-171-beta-b1-f6c4d8`, `unruffled-torvalds-a9f147`. `sprint1` birleşmemiş bir commit taşır, dokunulmaz. `pensive-bhabha-b9cbb9` commit'siz deneme, kurucu elle arşivleyebilir.
- **Çalışan süreç:** `beta-b2` uygulayıcı oturumu; #184 Codex Cloud görevi teslim etti.
- **Sıradaki:**
  1. #195: Windows denetimi, ACCEPT, Y-027 ş6 ve Y-019 ile birleştirme.
  2. B2 teslimini incelemek; denetçi ACCEPT'iyle birleştirmek; B3 oturumunu başlatmak (18:44'e dek).
  3. Sprint sonu raporu: mock ile gerçek kanıt ayrımı, bekleme dakikası, ilk kabul, açık entegrasyon ve güvenlik kapıları.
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
