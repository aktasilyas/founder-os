# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 29 Kasım 2026, ~20:50 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`). PoC-A satırları teslimden sonra yeniden yazıldı.
- **origin/main:** `537273e`. Açık PR: #84 (PoC-A teslimi, taslak, uç `0573270e`), #87 (bakım: A54–A58, Y-021 bitene; kurucu birleştirir) ve bu devir PR'ı. Etkin uygulayıcı işi yok; makinede deney kaynağı kalmadı (aşağıda). Köprü kapalı. Ana kopya `main`'de ve temiz.
- **Yön:** K-034 (yetki devri), K-035 (gözetimli iş grubu), K-036 (P-F), K-037 ve K-038 (PoC-A) yürürlükte. Sınıf içi işte CTO planı yazar, oturumu başlatır, inceler, birleştirir (Y-019); sınıf dışı ve `risk:guvenlik` işte kurucu başlatır ve birleştirir.
- **İkinci iş grubu (29 Kasım, akşam):**
  - **P-E bitti** (#77, PR #80, `31e7b16`): `bridge/nuget.config`, paket ve denetim kaynağı yalnız nuget.org; ~10 dk, 0 düzeltme; denetçi ACCEPT ve birleştirme.
  - **P-F bitti** (#78, PR #83, `537273e`; sınıf dışı, Y-021 bitti): F0-5 test azalma kapısı. 47 dk, 0 düzeltme, 973 test. Kurucu birleştirdi. **F0-5 kapanmadı.**
  - **PoC-A ölçümü bitti, geri alındı; teslim incelemede** (#16, `durum:inceleme`, `risk:guvenlik`, Y-022, plan r3 blob `1f047527`; PR #84 uç `0573270e`). Sonuç (okuma kuralıyla): dosya ve program sınırı ölçüldü (D3 yalnız `cmd.exe` yolu; `binfmt_misc` `WSLInterop` kaydı ve herkese yazılabilir `/run/WSL/1_interop` soketi duruyor, denenmedi); dağıtımlar arası ağ sınırı yok (N3; ağ ad alanı ortak); ana makineye ağ erişimi ölçülemedi (N2). **A bu hâliyle aday değil.** Geri alma tamam: iki dağıtım kaldırıldı, `<deney-kök>` silindi, "önce/sonra" eşleşti. Kalan iz: Başlat menüsünde iki boş klasör (`FOS-POCA-K`, `FOS-POCA-D`). Sapma: N2'de güvenlik duvarı istemi yanlışlıkla onaylandı, iki gelen kuralı oluştu; kurucu kural adıyla kaldırdı, salt okunur doğrulandı (#16 yorum 7259682836 ve 7259771827). Mimar ACCEPT (#16 yorum 7259868713, iki bloklamayan notla); denetçi talebi `F0-2b/POC-A-TESLIM` T1 (PR #84 yorum 7259869045), yanıt bekleniyor.
- **Son test (mimarın koşusu, `main` `537273e`, SDK 10.0.404):** `dotnet restore --locked-mode` temiz; `dotnet build -warnaserror` 0 uyarı, 0 hata; `dotnet test` 973/973 (`net10.0`). Mobil `flutter test` 1160/1160 (SPRINT-1 kabulünden; mobil ağacı değişmedi).
- **PoC-A'dan sonra:** denetçi ACCEPT verirse `gh pr ready 84`; PR'ı kurucu birleştirir; Y-022 birleşmeyle biter (`YETKILER.md`'de "Biten"e taşı; yönetim PR'ı). Sonra kurucuya tek karar kartı: (A) aynı hatta ikinci dar ölçüm (ağ kısıtı, interop soketi ve `binfmt_misc` kanalı, `/usr/lib/wsl/drivers`, WSLg; ana makinede dinleyici açmadan), (B) tam sanal makine (Home sürümünde Hyper-V yok; seçenek ve maliyet araştırması gerekir), (C) beklet. Karttan önce hazır seçenekleri kendin araştır (K-028). Ders: ana makinede dinleyici açan adım güvenlik duvarı istemi çıkarır; sonraki planda böyle adım olmaz.
- **`ACIK-KONULAR.md`:** A54–A58 PR #87'de (A54 yüksek öncelik: kalıcı kullanıcı ortamındaki köprü belirteci ve iki üçüncü taraf anahtarı; gerçek ajan koşusundan önce çözülmeli). Birleşene dek kaynak PR #87'dir.
- **Sıradaki işler (öneri):** (1) PoC-A denetçi turu, birleştirme ve sonuç kartı; (2) yukarıdaki sır envanteri planı (`risk:guvenlik`, önce salt okunur); (3) CI ölçüm PR'ı (yönetim; kurucu; denetçiyle uzlaşılan sınırlar: tek kontrollü ölçüm, resmi koşucu, ödeme yöntemi yok); (4) F0-5'in kalan dilimi; (5) ticari koşullar özeti (K-030 karar 3). Planları tek PR'da yazma: sınıf dışı plan sınıf içi planı bekletir (PR #75 ikiye bölündü).
- **Denetçi:** akşam dokuz tur; dördü CHALLENGE ya da PARTIAL (hepsi geçerliydi, hepsi ikinci turda kapandı). Bekleyen yanıt yok. Kendiliğinden tetiklenemez; kurucu "GitHub'a bak" ile tetikler.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020 (hiç kullanılmadı; kurucu gözetim süresi söylemedi), Y-022 (yalnız PoC-A; teslimle biter). Y-021 bitti; "Biten"e taşınması PR #87'de. Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Bekleyen kurucu işleri:** PR #87'nin birleştirilmesi; denetçi ACCEPT'inden sonra PR #84'ün birleştirilmesi; isterse Başlat menüsündeki iki boş klasörün silinmesi; GitHub CLI OAuth yetkisinin iptali ve güvenlik günlüğü (kayıtta hâlâ "önerildi"; yeniden sorma); `main` için dal koruması; iki Codex klonunun ve eski sentetik klasörlerin kaldırılması; #24, #55, #18, #10, #8, #6 issue'larının akıbeti (mimar önce öneri getirir). İşveren verisi beyanı PoC-A oturumunda verildi (#16 yorum 7259153239).
- **Worktree'ler ve oturumlar:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD), `sprint1` (bakılacak), uygulayıcı worktree'leri (uygulama temizler). FOS-IS 77 arşivlendi. **FOS-IS 78 arşivlenemedi** (otomatik izin sınıflandırıcısı reddetti; kurucu elle arşivleyebilir). Önceki CTO oturumu ("FOS CTO") arşivlenmedi.
- **Ölçüm (K-016, 29 Kasım akşam oturumu):** kurucu bu oturuma 17 ileti yazdı; 9'u "GitHub'a bak", 2'si birleştirme bildirimi, 3'ü karar ya da onay. Rapor ya da prompt taşıma: 0. Uygulama süreleri: P-E ~10 dk, P-F 47 dk; düzeltme turu 0. Token ölçülmedi.
- **Dersler (29 Kasım akşam):**
  - Ön koşulu yazarken kendi çalışma ortamında tutup tutmadığını denetle: "ortamda belirteç varsa dur" hiçbir Code oturumunda tutamıyordu ve canlı oturumu durdurdu.
  - Plandaki sayısal sınırın neyi saydığını yaz ("beşten fazla" test mi, yer mi).
  - Yetki satırı plan blobuna bağlıysa plan düzeltmesi ile yetki güncellemesini **aynı PR'da** getir (`git hash-object` ile blobu önceden hesapla; PR #85).
  - Oturum bildirimiyle başlayan turda gözetim tanımlı değilse yalnız oku; yerel test ve kabul kurucunun iletisini bekler. Kurucu grubu başlatırken bitiş saati söylerse Y-020 bu beklemeyi kaldırır; bu oturumda hiç söylenmedi, sorulabilir.
  - Kurucunun başlattığı oturum CTO'ya bildirim göndermez ve bağlanamaz; durumu issue ve PR'dan izle.
  - Kabuk heredoc'u içinde Python ve kesme işaretli metin bozuluyor; betiği ve gövdeyi dosyaya yaz.
- **Yeni oturumun ilk görevi:** `/fos-cto`; PR #84'teki denetçi yanıtına bak ve gerekeni yap; PR #87 birleştiyse worktree'sini kaldır; sonra F0-2b sonuç kartı ve A54 için salt okunur sır envanteri planı (`risk:guvenlik`).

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
