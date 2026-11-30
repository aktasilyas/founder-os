# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 30 Kasım 2026, ~14:00 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `7b90ff8`. Ana kopya `main`'de ve temiz. Köprü kapalı. Etkin uygulayıcı: FOS-IS 139 (RADAR-2b, Claude Code, Sonnet 5.5; Y-011 ile başlatıldı, kendi worktree'si).
- **Açık PR:** #99 (GECE-1, isteğe bağlı, çakışmalı) ve bu devir PR'ı. RADAR-2b teslim PR'ı uygulayıcıdan gelecek.
- **Yön:** K-044, odak Founder OS: ana akış (fikir → ajan ekibi → ürün) önce, Ink Kit yan hat. K-045 ve K-046: Codex Cloud sınıf içi sürekli uygulayıcı (Y-027). Yerel Codex yok.
- **Sürmekte (fikir–proje bağı):** RADAR-1'de bağ kalıcı değildi; aynı "go" fikirden ikinci proje açılabiliyordu.
  - **RADAR-2a** (#137, köprü, Codex, `risk:orta`): **bitti.** `sourceIdeaId` saklanır ve döner; aynı fikirden arşivlenmemiş proje varsa 409 `ideaHasProject` (var olan proje kimliğiyle); şema v6. PR #141 uç `959a1c6` (`6ee74bc` yalnız ara commit'ti); mimar ACCEPT ve Windows 1151/1151 (mimar beyanı), Codex Linux raporu 1148 geçti/3 atlandı; denetçi `RADAR-2A/TESLIM` T1 ACCEPT; mimar Y-027 şart 6 ile birleştirdi (`7b90ff8`). Düzeltme turu 0. Not: `Schema.sql` hâlâ v5'i tarif ediyor; sonraki şema işinde taşınabilir.
  - **RADAR-2b** (#139, telefon, Claude Code, `risk:dusuk`, Y-017): plan `main`'de (PR #140, denetçi Y-008), `durum:onayli`, oturum başlatıldı (taban `7b90ff8`). Issue gövdesinde denetçinin bağlayıcı teslim notu: boş ya da geçersiz `projectId`'de yönlendirme yok, rota parametresi kodlanır, eski köprü yanıtı test edilir, 409'dan sonra ikinci istek yok. Yazma kapsamı yalnız `mobile/**`.
  - İkisi birleşince uçtan uca deneme yalnız kurucu başındayken ve sentetik fikirle (K-024 şart 2).
- **Bugün biten (30 Kasım):** MA-1 ve MA-2 (PR #122, #121), RADAR-1 (PR #131), HAFIZA-1 ve HAFIZA-2 (PR #127, #134, Codex), BAKIM-1 (PR #135, Codex), Ink Kit ÜRÜN-1a (özel depo). Ayrıntı git geçmişinde (önceki blok: commit `3053edb`).
- **Son test (mimarın koşuları, Windows):** köprü 1127/1127 (`19a71b0`), telefon 1275/1275 (`8f579e6`). Codex Linux: 0 düşen, 3 görünür atlama.
- **K-016 ölçümü (mimar beyanı; birleştiren yorumdaki beyandan sayıldı, bağımsız doğrulanmadı):** 30 Kasım, #10 yorum 7275892919. 25 PR birleşti (mimar 10, denetçi 6, kurucu 3, belirsiz 6); teslimlerde düzeltme turu 0; PR açılıştan birleşmeye ortanca 15 dk. Kurucu yükü: Codex görevini başlatmak (bugün 4) ve teslimden sonra "GitHub'a bak".
- **Bulgular:** Kararsız test adayı A57 izleniyor. İstek gövdesi okuma sınırı ve gerçek depo doğrulaması ileride bakım konusu (denetçi, #122).
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027. Y-025 yürürlükte değil (PR #99). Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projeyle. N1, B2, B4 ve A54 açık. Gözetimsiz yerel çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Worktree (mimar beyanı):** eski kopyalar ve FOS-IS 119, 120, 126 oturumları 30 Kasım'da temizlendi ve arşivlendi. Kalan: `sprint1` (birleşmemiş bir commit; dokunulmadı), `cto-devir2` (bu PR).
- **Sıradaki:** (1) FOS-IS 139'un teslimini incele (fark yalnız planın Kapsam'ı, rapor, denetçinin teslim notu; `flutter test` ve `flutter analyze` kendi kopyanda); `risk:dusuk`, Y-019 ile birleştir. (2) İki dilim birleşince uçtan uca deneme yalnız kurucu başındayken, sentetik fikirle (K-024). (3) Sonraki Codex işi için ayrık köprü işi: istek gövdesi sınırı (#122 notu) aday.
- **Dersler:** Codex Cloud teslimi bildirimsiz gelir; kurucunun iletisiyle gelen turda önce açık PR'lara bak. Birleştireni kayıttan sayarken yorumdaki beyana dayan; aynı GitHub hesabı her rolü gösterir.
- **Yeni oturumun ilk görevi:** `/fos-cto`; "Sıradaki" (1)'den başla.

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
