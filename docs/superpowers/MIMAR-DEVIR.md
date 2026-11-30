# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 30 Kasım 2026, ~01:00 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `647b645`. Açık PR: #99 (GECE-1 planı r3; denetçi T2 ACCEPT; yönetim dosyası, **kurucu birleştirir**), #101 (gece görevinin yol haritası PR'ı), bu devir PR'ı (#92). Etkin uygulayıcı işi yok. Köprü kapalı. Ana kopya `main`'de ve temiz.
- **Bu oturumda biten (29–30 Kasım gece):**
  - **P-G** (#96, PR #98): B-1 kalanı; #8 kapandı.
  - **PoC-C** (#16, PR #93, kurucu birleştirdi): VirtualBox denemesi aday değil; geri alındı, VirtualBox kaldırıldı, sistem kaydında fark 0. **F0-2b yerel yalıtım araştırması için denetçi erteleme önerdi** (PR #93 yorum 7262248904); kurucu kararı olarak kayıtlı değil. Karar kaydedilene dek yeni hipervizör, PoC ya da ortam kartı açılmaz.
  - **SIR-1** (PR #91, `1a52ff8`): yalnız ad ve kapsam envanteri. Sırların kaldırıldığını, taşındığını ya da fiili mirası göstermez; A54 açık, gerçek ajan koşusundan önce çözülür.
  - **Ticari koşullar özeti** (PR #95, denetçi birleştirdi): `docs/superpowers/specs/2026-11-29-ticari-kosullar-ozeti.md`. Resmi rutin, yerel `claude -p` otomasyonundan ayrı; satış için API zorunluluğu yok.
  - **K-041** (PR #97): Y-020'deki gece penceresi kaldırıldı; gözetim şartı sürüyor.
  - **F1 ilk dilim** (planlar PR #100 ve #107): F1-1 hedefler köprü (#102, PR #106, `risk:orta`, denetçi ACCEPT), F1-2 günlük özet köprü (#104, PR #108), F1-3 hedefler telefon (#103, PR #105), F1-4 özet kartı telefon (#109, PR #110). Dört işte de tek teslim, düzeltme turu yok.
- **Son test (mimarın koşusu):** köprü 1056/1056 (`1eca7f6`, F1-2 ucu; `main`'de yalnız telefon değişti), telefon 1237/1237 (`db6ae83` = `main` mobil ağacı). Format ve analiz temiz.
- **Şema:** köprü veritabanı v5 (`goals`). İlk açılışta v4'ten geçer; eski veri korunur.
- **Kurucu test ediyor:** köprü yeni `main` ile yeniden başlatılacak, debug APK telefona kurulacak. Bugün ekranında Hedefler bölümü ve "Son 24 saat" kartı görünmeli. Geri bildirim yeni issue olur.
- **Kurucu geri bildirimi (30 Kasım 01:05):** F1 telefonda çalışıyor, ama tasarım ve fontlar beğenilmedi. Asıl yön: "öncelikle uygulamanın bel kemiği olan işlere odaklanalım; hedef ve son 24 saat gibi önemsiz ayrıntılara girmeyelim". F1'in sonraki dilimleri **durdu**. Bu yön ve "uçuş modu" (#55 yorum 7262764488) `KARARLAR.md`'de kayıtlı değil; kaydı kurucunun başında olduğu oturumun yönetim PR'ıdır.
- **Sıradaki (öneri):** (1) ana akışın (fikir → ajan ekibi → çalışan ürün) güvenilirliği: telefonda "FO Sentetik" projesi "Index köprü dışında değiştirilmiş" ile takılı, nedeni bulunur; (2) ilk gerçek ürüne giden en kısa yol kurucuyla konuşulur; (3) tasarım yönü (font ve kart düzeni için 2–3 görsel seçenek) ana akış ekranlarından başlar; (4) GECE-1 pilotu yalnız gerçek iş değeri olan bir belge işiyle ve kurucunun "geceyi aç" sözüyle; kurulum için kurucu gece deposunu açar ve App'i yalnız oraya kurar.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020 (saat penceresi yok, K-041). Y-024 PoC-C birleşmesiyle bitti ("Biten"e taşınması sonraki yönetim PR'ında). Y-025 yürürlükte değil; PR #99 birleşirse geçerli olur. Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projeyle; gerçek fikir ve gerçek proje yasak. N1, B2, B4 açık. Gözetimsiz yerel çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Worktree ve oturum artıkları:** `.claude/worktrees/` altında `cto-inceleme-98`, `cto-r105`, `cto-r106`, `cto-r108`, `cto-r110` ve `cto-apk` klasörleri. Git kaydından düştüler, ama klasörleri dosya kilidi yüzünden silinmedi; sonraki oturum `git worktree prune` ve klasör silme ile temizler. FOS-IS 96 arşivlendi. FOS-IS 102, 103, 104, 109 ve PoC-C'nin FOS-IS 16'sı arşivlenmedi: otomatik izin denetimi reddetti, kurucu kenar çubuğundan elle arşivleyebilir.
- **Ölçüm (K-016, 29 Kasım akşam–30 Kasım gece):** F1'in dört işi yaklaşık 70 dakikada birleşti; düzeltme turu 0. Kurucu iletilerinin çoğu birleştirme bildirimi ya da "GitHub'a bak". Prompt ya da rapor taşıma 0. Token ölçülmedi.
- **Dersler:**
  - Bir deney ya da kurulum önermeden önce olurluğu belgeden ve salt okunur kontrolle kanıtla. Üç PoC ve GECE-1 r1 bunu atladığı için boşa gitti.
  - Yönetim dosyasındaki şartı plan blobuna bağlarken ön koşulun bu hesapta tuttuğunu `gh api` ile önceden gör (kural kümesi yok, 404).
  - Köprü ile telefon arasındaki sözleşme planda sabitlenince iki uygulayıcı aynı anda, çatışmasız yürüyor.
  - Y-020 grubuna sonradan iş eklenemiyor; yeni iş kurucunun iletisiyle işlenir. Grubu kurarken bilinen bütün işleri baştan yaz.
- **Yeni oturumun ilk görevi:** `/fos-cto`; kurucunun telefon geri bildirimini oku, worktree artıklarını temizle, "Sıradaki" (1)'den başla (ana akış takılması). F1 sonraki dilim kartı hazırlanmaz.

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
