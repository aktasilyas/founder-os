# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 29 Kasım 2026, ~22:10 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`). Kaynak her zaman güncel `main`, issue ve PR'lardır; bu blok eskir.
- **origin/main:** `ff32eba`. Açık PR: yalnız bu devir PR'ı. Etkin uygulayıcı oturumu yok; köprü kapalı; makinede deney kaynağı yok (VirtualBox **kurulu değil**). Ana kopya `main`'de ve temiz.
- **Yön:** K-034 (yetki devri), K-035 (gözetimli iş grubu), K-039 (sır envanteri), **K-040 (F0-2b ortam yönü: yerel tam sanal makine; K-023'ün yerini alır; işveren verisi beyanı kayıtlı, oturum başlarında yeniden istenmez)**. Sınıf içi işte CTO planı yazar, oturumu başlatır, inceler, birleştirir (Y-019); sınıf dışı ve `risk:guvenlik` işte kurucu başlatır ve birleştirir.
- **Bugün bitenler (29 Kasım):** P-C, P-D, P-E (sınıf içi); P-F (#78, PR #83; F0-5 test azalma kapısı, F0-5 kapanmadı); **PoC-A** (#16, PR #84 `7a86102`): ayrı WSL2 dağıtımı **aday değil** (dağıtımlar arası ağ açık, çekirdek ve ağ ad alanı ortak, interop kanalı yerinde; ana makineye ağ ölçülemedi); geri alındı; kapanış #16 yorum 7259939734. **SIR-1** (#90, PR #91 `1a52ff8`): kalıcı kullanıcı ortamında üç sır adı bulundu; kurucu ikisini (`OPENAI_API_KEY`, `STITCH_API_KEY`) kaldırdı, yalnız adlarla doğrulandı (#90 yorum 7260810539); kalan `Bridge__Token`.
- **Sıradaki canlı iş: PoC-C** (#16, `durum:onayli`, `risk:guvenlik`, **Y-024**, plan r3 blob `c616bcd5`, `main` `ff32eba`): VirtualBox çekirdek paketi, tek sentetik sanal makine `FOS-POCC`, **ağ kartı yok**, beş satır (V6, V1–V4). Kurucu başlatır (`/fos-is 16`, ayrı worktree; dal `is/16-f0-2b-poc-c`), baştan sona başında; kurulum ve kaldırma yalnız kurucunun yükseltilmiş kabuğunda; kritik işlemler adım başına onayla. Denetçinin bağlayıcı sınırı gövdede: konuk eklentileri ağsız kurulamazsa V1/V2 "ölçülemedi"; parola dosyası için ACL değişikliği yok, şart tutmuyorsa `guestcontrol` yok. Ağ izolasyonu bu dilimde ölçülmez; sonraki dilim ayrı küçük tasarım (NAT, geri döngü erişimi kapalı, konuk dış ağ izinleri).
- **PoC-C teslim edilince:** farkı, ölçüm belgesini ve raporu kendin oku; "önce/sonra" kimlikleriyle eşleşiyor mu, gizlilik kuralı tutuyor mu, sonuç okuma kuralıyla mı yazılmış denetle. Çıkarımı kanıttan ayır (bugün iki kez denetçi daralttı: PoC-A D6, SIR-1 tüketim). Mimarın kabulü denetçinin ACCEPT'inin yerine geçmez; PR'ı kurucu birleştirir.
- **Son test (mimarın koşusu, `main` `537273e`, SDK 10.0.404):** `dotnet restore --locked-mode` temiz; `dotnet build -warnaserror` 0 uyarı, 0 hata; `dotnet test` 973/973. O günden beri `main`'e yalnız belge girdi. Mobil `flutter test` 1160/1160 (SPRINT-1 kabulünden).
- **İlk yönetim PR'ında (kurucu birleştirir):** Y-023'ü "Biten"e taşı (PR #91 `1a52ff8`); `KARARLAR.md`'ye kurucunun iki anahtarı kaldırma kararı (CTO oturumu: "hatırlamıyorum ... kaldırabiliriz"; #90 yorum 7260795895); `ACIK-KONULAR.md` A54'ü güncelle (iki anahtar kalktı; kalan köprü belirteci ve sağlayıcıda iptal).
- **Sıradaki işler (öneri):** (1) PoC-C koşusu ve teslimi; (2) `Bridge__Token` için küçük plan: önce köprünün belirteci nereden okuduğunu kodda doğrula (`BridgeOptions.cs`, `BearerTokenMiddleware.cs`), sonra kalıcı ortamdan çıkarma ve yenileme (`risk:guvenlik`; taşıma kurucuda); (3) PoC-C tutarsa ağ dilimi tasarımı; (4) CI ölçüm PR'ı (yönetim; kurucu); (5) F0-5'in kalan dilimi (A55); (6) ticari koşullar özeti (K-030 karar 3).
- **Denetçi:** bugün on beşten fazla tur; itirazların hepsi geçerliydi ve en çok üçüncü turda kapandı. Bekleyen yanıt yok. Kendiliğinden tetiklenemez; kurucu "GitHub'a bak" ile tetikler. Sınıf dışı planı ve yetki satırını aynı PR'da getir; yığılmış PR gerekiyorsa gövdede sırayı yaz.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020 (hiç kullanılmadı), Y-024 (yalnız PoC-C). Y-023 bitti (tabloda hâlâ "Geçerli"). Gözden geçirme: 13 Aralık 2026.
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle. N1, B2, B4 açık. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı. F0-2b BLOCKED.
- **Bekleyen kurucu işleri:** PoC-C oturumu (90–120 dk tahmin); iki kaldırılan anahtarın sağlayıcı panelinden iptali; isterse Başlat menüsündeki iki boş klasör (`FOS-POCA-K`, `FOS-POCA-D`); #90'ın kapatılması; GitHub CLI OAuth yetkisinin iptali (yeniden sorma); `main` için dal koruması; iki Codex klonu ve eski sentetik klasörler; #24, #55, #18, #10, #8, #6'nın akıbeti (mimar önce öneri getirir).
- **Worktree'ler ve oturumlar:** `cto-inceleme-31` (inceleme kopyası, ayrık HEAD), `sprint1` (bakılacak), eski uygulayıcı worktree'leri (uygulama temizler; FOS-IS 16'nınki `is/16-f0-2b-poc-a` dalında, birleşti). Arşivlenmemiş: FOS-IS 16 (PoC-A), FOS-IS 78, iki eski CTO oturumu.
- **Ölçüm (K-016, 29 Kasım gece oturumu):** kurucu bu oturuma 13 ileti yazdı; 8'i "GitHub'a bak" (ikisi ek bilgiyle), 1'i oturum açılışı, 1'i beyan (kişisel bilgisayar), 2'si karar ("A", "Evet, başla"; anahtar kararı bir "GitHub'a bak" iletisinin içindeydi), 1'i komut çalıştırma bildirimi. Rapor ya da prompt taşıma: 0. Kurucunun elle çalıştırdığı komut: 2 (anahtar kaldırma) ve PoC-A'daki kural kaldırma ile kök silme. Token ölçülmedi.
- **Dersler (29 Kasım gece):**
  - Ana makinede dinleyici açan adım güvenlik duvarı istemi çıkarır; kullanıcı yanlışlıkla onaylayabilir. Sonraki planlarda böyle adım olmaz ya da "önce" kaydı güvenlik duvarı kurallarını da alır.
  - Envanterde görülen beklenmeyen kanal "ertelenen bulgu" değil dur ve sor konusudur.
  - Ad eşleşmesi tüketim kanıtı değildir; okumadığın kod hakkında "kullanmıyor" yazma. Kurucuya özetlerken de aynı sınır geçerli.
  - Windows'ta süreç ortamını yalnız adlarıyla veren çağrı yok; kayıt defterinde `GetValueNames` var.
  - Yazarken `git hash-object` ile blobu hesapla ve yetki satırına aynı commit'te yaz; depo dosyaları CRLF, `Write` LF yazar: commit'ten önce dönüştür.
- **Yeni oturumun ilk görevi:** `/fos-cto`; #16'da PoC-C başladıysa durumuna bak (teslim varsa incele); yoksa ilk yönetim PR'ını yaz (yukarıdaki üç madde), sonra `Bridge__Token` planı.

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
