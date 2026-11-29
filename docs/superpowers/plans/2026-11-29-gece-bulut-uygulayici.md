# GECE-1: bulutta gece pilotu (tek gece, tek belge işi, taslak PR)

Sürüm r3. r1: ana depoda kural kümesi varsayıyordu; GitHub Free özel depoda tutmuyor. r2: ayrı gece deposu. r3: denetçi `GECE-1/PLAN` T1 PARTIAL_ACCEPT/ADAPT (PR #99 yorum 7261957308). İlk adım tek gecelik bir pilottur; kod işi ve kuyruk sonraya kaldı.

Sınıf: `risk:yuksek` (yeni yürütme yolu). Karar: K-042. Yetki: Y-025 (yalnız bu pilot). Yazan: mimar. Kurucu birleştirir.

## Beş satır

- **Sonuç:** kurucu uyurken bir resmi Claude Code rutini, ayrı bir gece deposunda, önceden sabitlenmiş tek bir belge işini yapar ve taslak PR açar. Sabah mimar farkı okur ve ana depoya taşır.
- **Neden:** gece ilerlemesi (kurucu, 29 Kasım). Yerelde gözetimsiz çalışma kapalı kalır (A54; tüketici koşulları §3(7), PR #95). Rutin, sağlayıcının insan başında değilken koşmak için sunduğu resmi özelliktir.
- **Ölçülen:** rutin gerçekten yalnız gece deposuna erişebiliyor mu, iş sabaha temiz bir taslak PR olarak çıkıyor mu, kaç dakika ve ne kadar kota harcıyor.
- **Maliyet:** ücret yok. Koşu Max kullanım sınırından düşer. Kullanım kredisi kapalı.
- **Dur:** kimlik ya da kapsam doğrulaması tutmazsa, rutin kota, ek ücret ya da izin isterse, koşu biter ve kapatılır.

## Hazır seçenekler (K-028)

| Seçenek | Karar |
|---|---|
| Claude Code rutini, tek seferlik zamanlanmış koşu (`code.claude.com/docs/en/routines`, `.../cloud-environments`; 29 Kasım 2026'da okundu) | **Seçildi.** Resmi özellik, ek araç yok |
| Ana depoda kural kümesi ile rutin | Ret: GitHub Free özel depoda uygulanmıyor; plan yükseltmek harcama |
| Yerel zamanlanmış görev | Ret: gözetimsiz yerel yürütme |
| GitHub Actions üzerinde `claude` | Ret: API anahtarı, ücret, `.github/**` |

## Gece deposu

- Kurucunun hesabında **bağımsız** özel depo `founder-os-gece`. Ana deponun çatalı ya da aynası değildir.
- İçerik: geçmiş taşınmaz. Mimar yalnız pilot işinin gerektirdiği, onaylı ve sır taramasından geçmiş dosyaların temiz bir anlık görüntüsünü tek commit olarak koyar. Liste ve ana depodaki SHA'ları issue'ya yazılır.
- Actions kapalı. Depoda sır, ortam değişkeni ve başka bağlayıcı yok.
- Claude GitHub App **yalnız bu depoya** kurulur ("Only select repositories"). Kurucunun belirteci (`/web-setup`) ve OAuth yedeği kullanılmaz.
- Rutinin bulut ortamı: ağ kipi "Limited", sır yok, kurulum betiği yok.

## Pilot işi

- Tek, sabit bir belge işi. Görev metni rutinin isteminde sabittir. Kaynak issue, taban SHA ve izinli yol mimarın kaydındadır (ana depo, bu issue). Gece deposundaki issue ya da etiketler yetki kaynağı sayılmaz.
- Yeni kod, bağımlılık, çalıştırılabilir dosya ya da ayar yok. Yalnız sentetik ya da izinli, temiz içerik.
- Çıktı: gece deposunda bir dal ve taslak PR. Birleştirme, etiket ve başka işlem yok.

## Görevler

**Görev 1 (kurucu, ~5 dk):** gece deposunu açmak (boş, özel, Actions kapalı). Claude GitHub App'i yalnız bu depoya kurmak. Hesap işlemi olduğu için kurucu yapar; mimar adımları tarif eder.

**Görev 2 (mimar, kurucu başındayken):**
- Temiz anlık görüntüyü gece deposuna koymak.
- Rutini tek seferlik koşu olarak kurmak: API ya da GitHub tetikleyicisi yok, tekrar yok.
- **Aynı rutin oturumunun başında** iki doğrulama, sonuçları dökümde yazılı olarak:
  - Etkin GitHub kimliği ve kapsamı okunur.
  - Ana depo okunmaya çalışılır; erişim reddi beklenir. Yalnız 404 görmek yeterli kanıt değildir: kimlik ve izinli depo listesiyle birlikte okunur. Biri tutmazsa oturum işe başlamadan durur.

**Görev 3 (gece):** tek koşu. Bitince rutin kapalıdır.

**Görev 4 (sabah, mimar):**
- Rutin dökümünü okumak: reddedilen istek, izin sorusu, kota uyarısı.
- Gece dalını yerelde **checkout etmeden** farkı okumak (`git fetch` ve `git diff`, ya da `gh api`). Yerelde test, derleme ve hook çalıştırılmaz.
- Yalnız onaylı belge farkını ana depoda `main`'den açılan temiz bir dala uygulamak. Yolların izinli olduğunu ve içeriğin gece PR'ındaki uçla aynı olduğunu SHA ile göstermek. PR açmak ve Y-019 ile birleştirmek.
- Ölçüm issue'ya: süre, kota etkisi, kurucunun harcadığı dakika, sorunlar.

## Ertelenen (DEFER)

.NET ve Flutter kurulum betiği, kod işi, `fos-is` becerisi değişikliği ve gece başına üç koşuluk kuyruk. Kod işi için pilot sonucundan sonra ayrı küçük karar gelir (izole test ortamı gerekir).

## Kabul

Görev 1–4'ün kanıtı issue'da. Denetçinin ACCEPT'i ve kurucunun birleştirmesi. Etkinleştirme için kurucunun ayrı "geceyi aç" sözü.
