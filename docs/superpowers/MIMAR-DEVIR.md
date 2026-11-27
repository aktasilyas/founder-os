# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 27 Kasım 2026, 18:55 (UTC+3). Yazan: CTO (Code oturumu "FOS CTO"; bağlam bir kez özetlendiği için devrediyor).
- **origin/main:** `26f6f16` (PR #15, F0-2 deneme, merge commit). Açık PR yok (bu devir PR'ı hariç). Birleşmiş eski uzak dallar duruyor; silme kurucunun kararı (#8).
- **Worktree'ler:** `fos-is-7-daaaac` (`69481a9`) ve `fos-is-7-da2367` (`is7-r1`, `209ec49`): bitmiş #7 uygulayıcı oturumlarının. Kurucu oturumları arşivler. Ana kopya `main`'de ve temiz. Çalışan köprü, deneme ya da test süreci yok; yerel WIP yok.
- **Son test:** `dotnet test` 822/822, mimarın kendi koşumu (`939ba49`; ürün kodu `26f6f16`'ya dek değişmedi).
- **Bugün biten:**
  - F0-2 deneme (#7 kapandı, `durum:bitti` kurucunun sözüyle). Mimar ve denetçi ACCEPT (`F0-2/TESLIM-T1`), kurucu birleştirdi. Kalıcı izolasyon kabulü değil.
  - KOORD-2 P1 (#19 kapandı). Codex salt okunur görevi Nesil 6'da tamamladı; rapor doğrudan GitHub'a geldi. Mimar ve denetçi ACCEPT (`KOORD-2/P1-RAPOR`).
- **Açık işler:**
  - #16 F0-2b (`durum:taslak`, `risk:guvenlik`): girdiler B1–B9, NET-1, T1, Z7, Z8. P0: B2 (`ProjectsRoot` ACL), B4 (vekil erişim). Plan, kurucunun ortam seçiminden sonra yazılır.
  - #18 KOORD-2: sıradaki P4, Codex'in ilk yazma görevi. Şartlar denetçide (yorum 7222306794): dar, geri alınabilir, çakışmasız kapsam; ayrı yetki kaydı; önce izin envanteri (hesap bağlayıcıları, varsayılan `auto_review`, onaylayıcı kullanıcı). P6 ölçümü altı koşunun hepsini sayar.
  - #10 geçiş, #6 KOORD-1, #8 bakım: önceki durum; değişmedi.
- **Codex düzeni (kurucu, 27 Kasım akşamı: "Şimdilik GitHub yeter"):** Codex'i kurucu başlatır, iş ve rapor GitHub'dan geçer. CTO'nun Codex'i başlatması yetkili değil.
  - Klon `founder-os-codex-p1` (`8f2eb06`) duruyor. Klonda iki, ana depoda bir `refs/codex/` denetim noktası var (ağaçları HEAD ile aynı). Silme kurucunun kararı.
  - Codex kural klasörü boş. Uygulamanın yeni sohbet varsayılanı `auto_review`; kurucu uygulama ayarlarından düzeltmeli.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008. Y-007 ve Y-009 bitti (bu PR Biten'e taşır). Seçenek A; B yok.
- **Bekleyen kurucu işleri ve kararları:**
  - Bu PR'ın birleşmesi (yetki dosyası ve `AGENTS.md` değiştiği için kurucu).
  - F0-2b ortam seçimi.
  - Deneme hesabından açılan iki Claude girişinin kapatılması.
  - Codex uygulamasında onaylayıcı varsayılanının kullanıcıya çevrilmesi.
  - K5 kabulü ve A44.
- **Açık riskler:** N1 açık. B2 ve B4 P0. Gözetimsiz yürütme kapalı. `main` korumasız. Kurucunun `gh` girişi geniş; Codex de onu kullanır.
- **Dersler (bugün):**
  - Codex altı koşuda da fail-closed davrandı ve depoya yazmadı. Duruşların nedeni plan değil işletim: onay penceresinde kalıcı izin, uygulamanın beceri eşlemesi, varsayılan onaylayıcı.
  - Uygulama `refs/codex/` denetim noktasını tur sonunda, Codex'in ölçümünden sonra yazar. Mimarın öncesi/sonrası karşılaştırması zorunlu.
  - Profil karşılaştırması ayar dosyasıyla sınırlı kalmamalı: hesap bağlayıcıları ve oturum kaydı da girer.
  - Denetçi yorumlarını ararken `since` süresini öncekiyle örtüştür, kimliğe göre ayıkla (iki kez kaçırıldı).
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra:
  1. Bu PR'ın denetçi yanıtı (`DEVIR/27K`) ve kurucu birleştirmesi.
  2. KOORD-2 P4 planı. Kapsam `bridge/` dışı ya da F0-2b ile ayrıştırılmış olmalı.
  3. Kurucunun ortam seçimiyle F0-2b planı.
  4. K-016 ölçümü #10'a, P6 ölçümü #18'e.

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
