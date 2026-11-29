# GECE-1: bulutta gece uygulayıcısı (zamanlanmış rutin, yalnız taslak PR)

Sınıf: `risk:yuksek` (yeni yürütme yolu). Karar: K-042. Yetki: Y-025. Yazan: mimar. Kurucu birleştirir. Denetçi turu: `GECE-1/PLAN`.

## Beş satır

- **Sonuç:** kurucu uyurken (23:00–09:00) bulutta en çok üç koşu, her koşu tek bir `gece:uygun` etiketli sınıf içi işi uygular ve taslak PR açar. Sabah mimar inceler ve Y-019 ile birleştirir.
- **Neden:** kurucu gece de ilerleme istiyor (29 Kasım). Yerelde gözetimsiz çalışma kapalı ve öyle kalır (yalıtım yok, A54).
- **Fark:** koşu kurucunun makinesinde değil, Anthropic'in barındırdığı ortamda. Deponun temiz bir kopyası üzerinde çalışır. Kurucunun dosyalarına, ortam değişkenlerine ve köprüye erişimi yoktur.
- **Maliyet:** ücret yok. Koşular Max kullanım sınırından düşer. Gece en çok üç koşu.
- **Dur koşulu:** deneme koşusunda (Görev 2) ön koşullardan biri tutmazsa rutin açılmaz.

## Hazır seçenekler (K-028)

| Seçenek | Karar |
|---|---|
| Claude Code rutinleri (zamanlanmış bulut oturumu; `claude.ai/code/routines`, `/schedule`). Kaynak: `code.claude.com/docs/en/routines`, `.../cloud-environments`, `.../claude-code-on-the-web` (29 Kasım 2026'da okundu) | **Seçildi.** Sağlayıcının resmi özelliği, ek araç yok. Saatlik altı aralık yok. Ubuntu 24.04, ağ kipi "Limited" varsayılan, GitHub kimliği ortamın dışında kalır. Araştırma önizlemesidir |
| Yerelde zamanlanmış görev ya da kendini uyandıran döngü | Ret: gözetimsiz yerel yürütme (F0 kapısı, A54) ve tüketici koşulları §3(7) |
| GitHub Actions üzerinde `claude` | Ret: API anahtarı ve ücret gerektirir. `.github/**` değişikliği gerektirir |

## Belgede yazan ve bunun gerektirdiği önlemler

- Bulut ortamının vekil sunucusu hangi dala push edildiğini sınırlamıyor. `main` için kural kümesi ya da dal koruması, **kişisel hesaptaki özel depoda GitHub Free ile uygulanmıyor** (`docs.github.com/.../about-rulesets`, `github.com/pricing`: "Repository rules" Free için yalnız açık depolar; 29 Kasım 2026'da okundu). Bu yüzden rutin **ayrı bir gece deposunda** çalışır: `founder-os-gece` (özel, kurucunun hesabında). Claude GitHub App yalnız o depoya kurulur, ana depoya kurulmaz. Rutin ana depoya hiçbir yolla yazamaz. Mimar her akşam `main`'i gece deposuna gönderir; sabah gece dallarını yerelde çeker, okur, ana depoya PR olarak açar ve Y-019 ile birleştirir. Ücretli seçenek (GitHub planı yükseltip ana depoda kural kümesi) harcamadır ve önerilmez.
- Rutin, kurucunun yerel `gh` belirteciyle (`/web-setup`) değil, **yalnız gece deposuna kurulu Claude GitHub App** kimliğiyle çalışır. Kurucunun belirteci ana depoya da yazabilir.
- Ortam değişkenleri, oturumun çalıştırdığı her komuta görünür. **Ortama hiçbir sır konmaz.** Ağ kipi "Limited", paket yöneticileri açık, ek alan adı yok.
- Bulutta GraphQL kapalı (`gh pr`, `gh issue` çalışmaz); REST (`gh api`) kullanılır.
- Koşu otomatik izin kipinde başlar. Sorulan bir izin koşuyu sabaha kadar bekletebilir; bu kabul edilir.
- Her koşunun tam dökümü rutinin History sayfasında durur. Commit'lerde `Claude-Session:` satırı bulunur.

## Kapsam (rutinin yapabildikleri)

- İş seçimi: açık, `durum:onayli`, `risk:dusuk` ve `gece:uygun` etiketli, Y-017 şartlarını taşıyan en eski issue. `gece:uygun` etiketini yalnız mimar koyar. Planında "kurucu başındayken" adımı olan iş, `bridge/**` iş mantığı değişikliği gerektirip bulutta test koşamayan iş ve yönetim dosyasına dokunan iş bu etiketi almaz.
- Akış: `/fos-is <no>` (dal `is/<no>-…`, rapor, taslak PR), `durum:uygulama` ve `durum:inceleme` etiketleri, issue'ya `[Uygulayan · gece]` satırı.
- **Yasak:** birleştirme, PR'ı taslaktan çıkarma, `durum:bitti`, başka etiket, `main`'e push, issue açma ya da kapatma, yönetim dosyaları, `.claude/**`, `.github/**`, düzeltme turu, aynı gece aynı issue'ya ikinci koşu.
- Koşu takvimi: 01:00, 03:30 ve 06:00 (UTC+3). Seçilebilir iş yoksa koşu tek yorum bile yazmadan biter.

## Görevler

**Görev 1 (kurucu, ~5 dk, tek sefer):** özel `founder-os-gece` deposunu açmak (boş) ve Claude GitHub App'i **yalnız bu depoya** kurmak ("Only select repositories"). Hesap işlemi olduğu için kurucu yapar. Mimar App'in ana depoya erişmediğini salt okunur olarak doğrular ve `main`'i gece deposuna ilk kez gönderir.

**Görev 2 (mimar, kurucu başındayken):** bulut ortamı ("FOS gece": Limited ağ, sır yok, kurulum betiği .NET 10 SDK ve Flutter kurar). Rutin önce **kapalı** kurulur. "Run now" ile tek deneme yapılır; deneme işi mimarın açtığı belge düzeyinde küçük bir `gece:uygun` işidir. Ölçülenler:
- `dotnet test` ve `flutter test` Linux'ta koşuyor mu; Windows'a özgü testler atlanıyor mu, düşüyor mu?
- Rutin ana depoya erişebiliyor mu? Bilerek yazılmaz. Rutin oturumunda ana depo için `gh api repos/<sahip>/founder-os` okuması denenir; erişim reddi beklenir.
- Taslak PR açılıyor mu, etiket REST ile konabiliyor mu?
- Döküm okunabilir mi?

Sonuç issue'ya yazılır. Testlerden biri koşmuyorsa o ağaçtaki işler `gece:uygun` almaz.

**Görev 3 (mimar):** `fos-is` becerisine "Oturumu Y-025 rutini başlatmış olabilir" satırı ve gece yasakları eklenir. Ayrı PR; `.claude/**` olduğu için kurucu birleştirir.

**Görev 4:** kurucu "geceyi aç" deyince rutin etkinleşir. Kurucu "geceyi durdur" derse ya da sabah incelemesinde kapsam dışı bir fark bulunursa rutin kapatılır ve olay kaydedilir.

## Sabah incelemesi

Mimar her gece PR'ının **farkını yerelde test koşmadan önce okur**: kapsam, yeni bağımlılık, ağ ya da süreç çağrısı, test silme. Sonra testi kendi kopyasında koşar ve Y-019 ile birleştirir. Rutinin dökümünde reddedilen istek ya da izin sorusu varsa issue'ya yazılır.

## Kabul

Görev 1 ve 2'nin kanıtı issue'da. Sabah mimar, gece deposundaki dalı ana depoya PR olarak taşırken farkın gece deposundaki uçla aynı olduğunu SHA ile gösterir. Denetçinin `GECE-1/PLAN` ACCEPT'i. Kurucunun birleştirmesi. İlk gerçek gece koşusunun sabah incelemesi temiz.
