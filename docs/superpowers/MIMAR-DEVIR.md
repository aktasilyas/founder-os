# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 30 Kasım 2026, ~15:30 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`). Bu oturum uzadı; kurucuya yeni CTO oturumu önerildi.
- **origin/main:** `66d4031`. Ana kopya `main`'de ve temiz. Etkin uygulayıcı oturumu yok. Köprü kurucunun penceresinde açık olabilir (30 Kasım uçtan uca denemesi için kurucu başlattı); mimar kapatmaz.
- **Açık PR:** #151 (TESLİM-1 planı; denetçi incelemesi ve Y-008 birleştirmesi bekliyor), #99 (GECE-1, isteğe bağlı, çakışmalı) ve bu devir PR'ı.
- **Yön:** K-044, odak Founder OS: ana akış (fikir → ajan ekibi → ürün) önce, Ink Kit yan hat. K-045 ve K-046: Codex Cloud sınıf içi sürekli uygulayıcı (Y-027). Denetçi: sıradaki işler kozmetik değil; teslim, doğrulama ya da ticari kanıt eksiği (PR #148, #147).
- **Bugün öğleden sonra biten (hepsi düzeltme turu 0):**
  - RADAR-2a (#137, Codex, PR #141): köprü `sourceIdeaId`, aynı fikirden ikinci proje 409 `ideaHasProject`, şema v6. Not: `Schema.sql` hâlâ v5'i tarif ediyor.
  - RADAR-2b (#139, Claude Code, PR #143): telefonda "Projeye git", 409'da var olan projeyi açma.
  - BİTİŞ-1 (#146, Claude Code, PR #149): biten projede sonuç kartı ("Geliştirme tamamlandı" ya da kapı ve ret notu); başarısız projede "Projeyi kaldır".
  - BAKIM-2 (#144, Codex, PR #148): 262144 bayt istek gövdesi sınırı (belirteçten önce ara katman, sunucu sınırı, `retry` 413).
  - Köprü tarafı uçtan uca deneme (#139 yorum 7276969897; mimar beyanı): sentetik projeyle ikinci proje 409, klasör yok. Telefon dokunuşları sürülmedi.
- **Sürmekte, TESLİM-1** (#150, köprü, Codex, `risk:orta`, Y-027): doğrulamaya dördüncü adım `flutter build apk --debug`; derlenmeyen iş doğrulamayı geçemez. Plan PR #151. Birleşince: onay bağı, `durum:onayli`, kurucu Codex'te başlatır. APK'yı telefona taşımak kapsam dışı ve ayrı güvenlik kararı (ajan kodunun kurucunun telefonunda çalışması; K-024, N1).
- **Son test (mimarın koşuları, Windows; mimar beyanı):** köprü 1158/1158 (`df3e143`, BAKIM-2 ucu), telefon 1314/1314 (`955bc59`, BİTİŞ-1 ucu). Codex Linux: 1155 geçti, 3 görünür atlama.
- **Bulgular:**
  - Kurucunun v5 yedeği (`bridge-v5-yedek.db`) WAL'sız; güvenilmez. Sonraki şema planında şart: köprü kapalıyken tutarlı SQLite yedeği (yedekleme mekanizması ya da yan dosyalarla tutarlı kopya), kopyada `integrity_check` ve geri yükleme denemesi (denetçi, PR #142). Mevcut yedeğe ve canlı veritabanına dokunulmaz.
  - Köprü gerektiren telefon çıkmazları (salt okunur tarama, 30 Kasım): durdurulmuş projeyi yeniden başlatma yok; arşivdeki projeler telefonda listelenmiyor (`?archived=true` var, telefon çağırmıyor); proje evresi kapıda ama kapı işi yoksa düğme yok.
  - Kararsız test adayı A57 izleniyor.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027. Y-025 yürürlükte değil (PR #99). Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projeyle. N1, B2, B4 ve A54 açık. Gözetimsiz yerel çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Worktree:** `sprint1` (birleşmemiş bir commit; dokunulmadı) ve bu PR'ın `cto-devir3` kopyası. Uygulayıcı oturumları (FOS-IS 139, 146) arşivlendi.
- **Sıradaki:** (1) #151 birleşince #150'nin onay bağı ve Codex istemi. (2) TESLİM-1 teslimini incele (fark yalnız Kapsam; Windows `dotnet test`); birleşince gerçek derleme kurucu başındayken sentetik projeyle gözlenir. (3) Paralel Claude Code işi: teslim, doğrulama ya da ticari kanıt eksiği (K-044 sıra 1–2); yazma kapsamı Codex işinden ayrık. Aday: elle girilen doğrulama kanıtı (fikir başına talep sinyali) ya da telefona teslim kararı kartı.
- **Dersler:** Alt ajan taramasının bulgularını plana koymadan önce koddan doğrula (aday 2 köprü kuralı yüzünden düştü). `merged` evresi yayın ya da çalışan ürün kanıtı değildir; arayüz metni bunu iddia etmez.
- **Yeni oturumun ilk görevi:** `/fos-cto`; açık PR'lara bak, "Sıradaki" (1)'den başla.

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
