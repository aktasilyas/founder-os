# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 29 Kasım 2026, ~20:25 (UTC+3); PoC-A canlı durumu 20:20'de düzeltildi (denetçi `DEVIR/GRUP-2` T1). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `537273e`. Açık PR: #84 (PoC-A, taslak, uygulayıcının dalı `is/16-f0-2b-poc-a`, uç yazım anında `bfd6b42`; ilerliyor) ve bu devir PR'ı. **Etkin uygulayıcı oturumu var (FOS-IS 16) ve makinede etkin deney kaynakları duruyor** (aşağıda). Köprü kapalı. Ana kopya `main`'de ve temiz.
- **Yön:** K-034 (yetki devri), K-035 (gözetimli iş grubu), K-036 (P-F), K-037 ve K-038 (PoC-A) yürürlükte. Sınıf içi işte CTO planı yazar, oturumu başlatır, inceler, birleştirir (Y-019); sınıf dışı ve `risk:guvenlik` işte kurucu başlatır ve birleştirir.
- **İkinci iş grubu (29 Kasım, akşam):**
  - **P-E bitti** (#77, PR #80, `31e7b16`): `bridge/nuget.config`, paket ve denetim kaynağı yalnız nuget.org; ~10 dk, 0 düzeltme; denetçi ACCEPT ve birleştirme.
  - **P-F bitti** (#78, PR #83, `537273e`; sınıf dışı, Y-021 bitti): F0-5 test azalma kapısı. 47 dk, 0 düzeltme, 973 test. Kurucu birleştirdi. **F0-5 kapanmadı.**
  - **PoC-A sürüyor** (#16, `durum:uygulama`, `risk:guvenlik`, Y-022, plan r3 blob `1f047527`): ayrı WSL2 dağıtımı dar ölçümü. Görev 1 bitti (`9fdbb4b`; ön koşullar r3 tuttu, "önce" kaydı). **Görev 2 bitti (`bfd6b42`, #16 yorum 7259553335): sistem değişti.** İmaj indirildi (SHA-256 eşleşti), `FOS-POCA-K` ve `FOS-POCA-D` içe aktarıldı (kurucunun üç kritik onayı), `<deney-kök>` var. **Geri alma yapılmadı:** iki `wsl --unregister` ve deney kökünün silinmesi kurucunun adım başına onayını bekliyor. Sıradaki D6; D6'dan önce başka ölçüm ve dinleyici yok. Hazırlıkta gözlenen tek 9p/drvfs bağının kimliği ve kapsamı değer ya da dosya okunmadan belirlenir; açık ya da belirsiz kimlik kanalında durulur (denetçi, PR #86 yorum 7259580553). **Bu satır eskir: esas kaynak #16'nın son yorumu ve PR #84'ün ucudur; yeni oturum etkin kaynak yok varsaymaz.** r2 ön koşul 3'te durmuştu (mimarın plan hatası; K-038).
- **Son test (mimarın koşusu, `main` `537273e`, SDK 10.0.404):** `dotnet restore --locked-mode` temiz; `dotnet build -warnaserror` 0 uyarı, 0 hata; `dotnet test` 973/973 (`net10.0`). Mobil `flutter test` 1160/1160 (SPRINT-1 kabulünden; mobil ağacı değişmedi).
- **PoC-A teslim edilince:** farkı, ölçüm belgesini (`bridge/spike/F0-2b-PoC-A.md`) ve raporu oku; "önce/sonra" kaydı eşleşiyor mu, iki deney dağıtımı ve `<deney-kök>` kaldırılmış mı, gizlilik kuralı tutuyor mu denetle. Kabul ölçütleri ve denetçinin bağlayıcı notları #16 gövdesinde. Mimarın kabulü denetçinin ACCEPT'inin yerine geçmez; PR'ı kurucu birleştirir. Sonuç plandaki "Sonuç nasıl okunacak" kuralıyla yazılır; aday ilan edilmez. Ağ erişimi görülürse A tam izolasyon adayı değildir; sonraki karar (ağ kısıtı ya da tam VM) kurucuya tek kart.
- **`ACIK-KONULAR.md`'ye yazılacaklar (bu oturumda yazılmadı; ilk belge PR'ında):**
  1. **Yüksek öncelik (denetçi, PR #85 yorum 7259214629):** kalıcı kullanıcı ortamında köprü belirteci (`Bridge__Token`) ve iki üçüncü taraf anahtarı duruyor. Önce salt okunur ad ve kapsam envanteri, sonra sır deposu ve ayrı düşük yetkili kimlik tasarımı; taşıma, iptal, yenileme yalnız ayrı kurucu yetkisiyle. Gerçek ajan koşusundan önce çözülmeli. Sızıntı kanıtı yok.
  2. F0-5'ten kalan: tek test sınırı (`F0_5_bugun_single_test_passes` açık), metinsel sayım ve gövde manipülasyonu, taban test sayısının saklanması, `flutter test --reporter json`. İlk gözetimli gerçek `flutter` koşusunda: nihai özetten sonra gelen duyuru ya da uyarı satırı doğrulamayı yanlış yere düşürüyor mu (P-F `Verifier` yalnız son dolu satıra bakar).
  3. Depo üstverisi güven sınırı (denetçi, PR #83 yorum 7259490823 madde 1): sabit taban ve uç nesne kimlikleri, incelenen SHA'nın birleştirmeye bağlanması, `replace` başvuruları.
  4. Kararsız test: `JobWorkerTests.Recovery_survives_a_refused_interrupted_save_and_keeps_serving` (uygulayıcı iki kez düştüğünü gördü; mimarın dört koşusunda düşmedi).
  5. F0-3'ten kalan: CI'da kilitli geri yükleme zinciri; kilitte `resolved` alanı sınırı; `bridge/spike/**` projelerinin yeni kaynak ayarıyla denenmesi; `bridge/AGENTS.md` komut satırı (yönetim dosyası). Mobil taraf (osv-scanner) ve sır taraması (gitleaks) başlamadı.
- **Sıradaki işler (öneri):** (1) PoC-A teslimi ve sonuç kartı; (2) yukarıdaki sır envanteri planı (`risk:guvenlik`, önce salt okunur); (3) CI ölçüm PR'ı (yönetim; kurucu; denetçiyle uzlaşılan sınırlar: tek kontrollü ölçüm, resmi koşucu, ödeme yöntemi yok); (4) F0-5'in kalan dilimi; (5) ticari koşullar özeti (K-030 karar 3). Planları tek PR'da yazma: sınıf dışı plan sınıf içi planı bekletir (PR #75 ikiye bölündü).
- **Denetçi:** akşam dokuz tur; dördü CHALLENGE ya da PARTIAL (hepsi geçerliydi, hepsi ikinci turda kapandı). Bekleyen yanıt yok. Kendiliğinden tetiklenemez; kurucu "GitHub'a bak" ile tetikler.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020 (hiç kullanılmadı; kurucu gözetim süresi söylemedi), Y-022 (yalnız PoC-A; teslimle biter). Y-021 bitti; `YETKILER.md`'de hâlâ "Geçerli" tablosunda, ilk yönetim PR'ında "Biten"e taşınacak. Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Bekleyen kurucu işleri:** PoC-A oturumunda kalan kritik adım onayları (iki kaldırma ve deney kökünün silinmesi dahil; oturum yarıda kalırsa geri alma yine kurucu gözetiminde ve Y-022 ile yapılır); GitHub CLI OAuth yetkisinin iptali ve güvenlik günlüğü (kayıtta hâlâ "önerildi"; yeniden sorma); `main` için dal koruması; iki Codex klonunun ve eski sentetik klasörlerin kaldırılması; #24, #55, #18, #10, #8, #6 issue'larının akıbeti (mimar önce öneri getirir). İşveren verisi beyanı PoC-A oturumunda verildi (#16 yorum 7259153239).
- **Worktree'ler ve oturumlar:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD), `sprint1` (bakılacak), uygulayıcı worktree'leri (uygulama temizler). FOS-IS 77 arşivlendi. **FOS-IS 78 arşivlenemedi** (otomatik izin sınıflandırıcısı reddetti; kurucu elle arşivleyebilir). Önceki CTO oturumu ("FOS CTO") arşivlenmedi.
- **Ölçüm (K-016, 29 Kasım akşam oturumu):** kurucu bu oturuma 17 ileti yazdı; 9'u "GitHub'a bak", 2'si birleştirme bildirimi, 3'ü karar ya da onay. Rapor ya da prompt taşıma: 0. Uygulama süreleri: P-E ~10 dk, P-F 47 dk; düzeltme turu 0. Token ölçülmedi.
- **Dersler (29 Kasım akşam):**
  - Ön koşulu yazarken kendi çalışma ortamında tutup tutmadığını denetle: "ortamda belirteç varsa dur" hiçbir Code oturumunda tutamıyordu ve canlı oturumu durdurdu.
  - Plandaki sayısal sınırın neyi saydığını yaz ("beşten fazla" test mi, yer mi).
  - Yetki satırı plan blobuna bağlıysa plan düzeltmesi ile yetki güncellemesini **aynı PR'da** getir (`git hash-object` ile blobu önceden hesapla; PR #85).
  - Oturum bildirimiyle başlayan turda gözetim tanımlı değilse yalnız oku; yerel test ve kabul kurucunun iletisini bekler. Kurucu grubu başlatırken bitiş saati söylerse Y-020 bu beklemeyi kaldırır; bu oturumda hiç söylenmedi, sorulabilir.
  - Kurucunun başlattığı oturum CTO'ya bildirim göndermez ve bağlanamaz; durumu issue ve PR'dan izle.
  - Kabuk heredoc'u içinde Python ve kesme işaretli metin bozuluyor; betiği ve gövdeyi dosyaya yaz.
- **Yeni oturumun ilk görevi:** `/fos-cto`; #16 ve PR #84'ün durumuna bak (PoC-A bittiyse incele, sürüyorsa bekle); `ACIK-KONULAR.md` ve `YETKILER.md` bakım PR'ını yaz (yukarıdaki beş madde, Y-021'in "Biten"e taşınması); sonra sır envanteri planı.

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
