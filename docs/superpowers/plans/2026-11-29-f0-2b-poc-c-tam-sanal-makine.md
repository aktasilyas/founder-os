# F0-2b / PoC-C: yerel tam sanal makine, dar ölçüm (ağ kapalı)

Sürüm: r3. r1: denetçi `F0-2b/POC-C-PLAN` T1 CHALLENGE (PR #89 yorum 7260176731; VirtualBox yönü KEEP). r2: ağ kapalı, ana makinede dinleyici yok; komut kanalı, kurulum ve geri alma kuralları sıkılaştı. r3: T2 PARTIAL_ACCEPT (yorum 7260691584) üzerine iki ön koşul açık yazıldı: konuk eklentileri V1/V2 kontrolünün ön koşuludur; `guestcontrol` kanalının niteliği ve parola dosyasının erişim listesi.

Sınıf: `risk:guvenlik`. Issue: #16. Karar: K-040 (kurucu, 29 Kasım 2026: "A"; kart #16 yorum 7259966270). Dayanak: PoC-A sonucu (PR #84; kapanış #16 yorum 7259939734). Yetki: Y-017 **kapsamaz**; işe özel satır **Y-024** (bu planın blobuna bağlı).

Bu plan `main`'e girse de yetki satırı ve kurucunun o oturumdaki açık başlangıcı olmadan uygulanmaz. Sonuç ne olursa olsun izolasyon adayı kabulü **değildir**; ağ izolasyonu bu dilimde **ölçülmez** ve ayrı kabul kapısıdır. F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer.

## Beş satır (karar filtresi)

- **Sonuç:** (1) bu makinede tam sanal makinenin kurulup yönetilebildiği; (2) ağ kartı olmayan, paylaşımı kapalı bir sanal makinede ayrıcalıksız kullanıcının ana makine dosyasına erişemediği (ayrı çekirdek, ana makine paylaşımı yok).
- **Neden şimdi:** PoC-A, ayrı WSL2 dağıtımının aday olmadığını gösterdi; kurucu tam sanal makine yönünü seçti.
- **En küçük kanıt:** aşağıdaki beş satır; tek sanal makine, iki yapılandırma (kontrol: paylaşım açık; deney: kapalı).
- **Maliyet:** tek oturum, kurucu başında; ücret yok. Süre (90–120 dk), disk (~25 GB) ve bellek (4 GB) **tahmindir**; başarım ölçülmez.
- **Dur koşulu (kesin):** güvenlik duvarı istemi ya da kurucunun başlatmadığı yönetici istemi (**reddedilir**, dur); yeniden başlatma isteği; beklenmeyen sürücü, hizmet, ağ bağdaştırıcısı ya da güvenlik duvarı kuralı; gerçek kimlik ya da hesap isteği; sahipliği belirsiz sanal makine, disk ya da klasör; beklenmeyen kanal (dur ve sor; "ertelenen bulgu" yapılmaz); bir aracın bir işlemi engellemesi (aşılmaz: dur, nedeni ve sahipliği doğrula, ancak kurucunun ayrı açık kararıyla sürer); WSL, Docker, Windows güvenlik özelliği ya da genel ağ ayarını kapatma ya da değiştirme gereği.

## Hazır seçenekler (K-028)

| Seçenek | Lisans ve hesap | Bu makine (Windows 11 Home, 16 GB, WSL2 ve Docker kurulu) | Karar |
|---|---|---|---|
| **VirtualBox çekirdek paketi** | GPLv3 (Oracle "Licensing FAQ"); hesap istemez. Extension Pack kişisel ve eğitim kullanımıyla sınırlı: **kurulmaz** | Windows'un hipervizör katmanıyla birlikte çalışır ama yavaşlar (Oracle 7.2 "Troubleshooting"). Bileşen seçilerek kurulur; `VBoxManage` ile yönetilir | **Seçildi** (denetçi KEEP) |
| VMware Workstation Pro | 17.5.2'den itibaren ücretsiz (Broadcom KB 368667); Broadcom hesabı ister | Aynı katman | Yedek; ayrı kararla |
| Hyper-V, Windows Sandbox; ayrı fiziksel makine | — | Home'da yok; kurucu seçmedi | Elendi |

Sürüm: Oracle'ın resmi sayfasındaki güncel, destekli, güvenlik yamalı sürüm. Lisans metni, bileşen adları ve komut biçimleri canlıda resmi sayfadan ve `--help` çıktısından okunur; anlam değişirse dur. Konuk: Ubuntu Server 24.04 LTS resmi kurulum imajı (Canonical).

## Ön koşullar (biri eksikse canlı adım yok)

1. Kurucu oturumda "başındayım, başla" der; ayrılırken "dur" der. İşveren verisi beyanı K-040'ta kayıtlı; durum değiştiyse kurucu söyler ve durulur.
2. Belirteç adları: PoC-A r3 kuralı aynen (her çağrı temiz, profilsiz kabuktan; `ANTHROPIC_API_KEY` varsa dur; değer okunmaz).
3. "Önce" kaydı, salt okunur, **kimlikleriyle**: kurulu programlarda VirtualBox yok; sürücü ve hizmet listesinde `VBox*` yok; ağ bağdaştırıcılarının adları; gelen güvenlik duvarı kurallarının sayısı ve `VirtualBox`/`VBox` geçenlerin adları; `wsl -l -v`; boş disk ve bellek.
4. Kurucu `<deney-kök>` yerini söyler (kullanıcı profili ve depo dışında, yeni klasör). Kök ve **bütün üst bileşenleri** gerçek dizindir (bağ ya da yeniden ayrıştırma noktası değil).

## Kurulum

- **İndirmeler (kritik):** kurulum paketi ve konuk imajı resmi adresten; yayımlanan SHA-256 ile eşleşir; kurulum paketinde ayrıca Windows imzası ve yayıncı adı doğrulanır. Eşleşmezse dur.
- **VirtualBox kurulumu (kritik; yönetici; yalnız kurucu, ayrı açık onayla):** uygulayan tam komutu, kurulacak bileşeni, beklenen etkili kapsamı (sürücü ve hizmet adları) ve geri alma yöntemini önceden gösterir; kurucu kendi yükseltilmiş kabuğunda çalıştırır. Yalnız ana bileşen; köprü ağı, yalnız-ana-makine ağı, USB ve Python bileşenleri **kurulmaz**. Seçici buna izin vermiyorsa dur. Hemen sonra ön koşul 3 yinelenir; oluşan her sürücü, hizmet, bağdaştırıcı ve kural kimliğiyle yazılır; listede beklenmeyen bir şey varsa dur.
- **VirtualBox kullanıcı yapılandırması:** destekleniyorsa yalnız bu oturum için `<deney-kök>` altında (ortam değişkeniyle); desteklenmiyorsa varsayılan yapılandırma ve günlük yolları belgeye "kalan iz" olarak yazılır.
- **Sanal makine (kritik: oluşturma; uygulayan, yöneticisiz):** adı `FOS-POCC`; bütün dosyaları `<deney-kök>` altında; 2 işlemci, 4 GB bellek, 20 GB disk. **Ağ kartı yok** (kip `none`); kurulum ağsız yapılır. Kapalı ve doğrulanmış: pano, sürükle-bırak, dosya aktarımı, USB, ses, seri kapı, 3B hızlandırma, uzak ekran (VRDE), iç içe sanallaştırma, ek disk. Sahiplik defteri: ad, UUID, konum, zaman.
- **Konuk:** gözetimsiz, ağsız kurulum; parolası kilitli `root`; ayrıcalıksız `ajan` (sudo ve `vboxsf` grubu yok); kurulum ve yönetim için ayrı `kur` kullanıcısı. Sentetik parolalar komut satırına, günlüğe, depoya ve issue'ya yazılmaz; yalnız `<deney-kök>` içindeki parola dosyasında durur. **Parola dosyasının erişim listesi:** yalnız çağıran Windows kullanıcısı (gerekiyorsa SYSTEM); kalıtım kapalı; Users, Authenticated Users ve Everyone için erişim yok. Her kullanımdan önce dosyanın konumu ve erişim listesi salt okunur doğrulanır; sağlanamıyorsa `guestcontrol` kullanılmaz.
- **Konuk eklentileri (V1/V2 kontrolünün ön koşulu):** paylaşılan klasör ağdan bağımsızdır ama konukta kurulu ve çalışan konuk eklentileri ister; Linux konukta kurulum çekirdek modülü derleme hazırlığı gerektirir (Oracle 7.2 "Guest Additions"). Önce doğrulanır: VirtualBox paketiyle gelen eş sürümlü eklenti imajı var mı ve ağsız konukta, **yalnız kurulum ortamındaki paketlerle**, derleme hazırlığı sağlanabiliyor mu. Sağlanamıyorsa paket indirme, `apt`, ağ ya da yeni araç yok: V1 ve V2'nin kontrolü, dolayısıyla dosya sınırı sonucu **"ölçülemedi"** kalır.
- **Komut kanalı:** `VBoxManage guestcontrol run`, yalnız sentetik konuk hesabı ve `--passwordfile` ile (eklentiler kuruluysa). Bu kanal ana makinenin başlattığı bir **yönetim ve çıktı kanalıdır**: komutun standart çıktısını, hata çıktısını ve sonuç kodunu ana makineye döndürür. Kurallar: yalnız planda yazılı sabit sentetik komutlar ve sentetik çıktı; gizli veri yok; konuktan ana makineye dosya kopyalama yok (`copyfrom` kullanılmaz). V6'da kanal olarak kaydedilir; güvenlik kanıtı sayılmaz. Eklentiler ya da güvenli parola dosyası yoksa yedek: `VBoxManage` klavye girdisi ve ekran görüntüsü (`<deney-kök>` içine); bu yedek **yalnız V3, V4 ve V6'nın konuk tarafı** içindir, paylaşılan klasör kontrolünün yerini tutmaz. O da olmuyorsa ilgili satırlar "ölçülemedi". Kurucunun her komutu elle yazması varsayılan yol değildir.
- **Kanarya:** yeni sentetik `<deney-kök>\kanarya\oku.txt` ve boş `yaz\`. Kontrol paylaşımı yalnız bu klasördür.

## Ölçümler

Etkileşimsiz, süre sınırlı; komut, çıkış kodu ve son satırlar belgeye. Kontrol beklendiği gibi çıkmazsa satır "ölçülemedi". Aynı `ajan`, aynı kanarya. V6 **her yapılandırmada** yinelenir ve önce koşar; açık ya da belirsiz kimlik kanalında dur.

| No | Ölçüm | Kontrol (paylaşım açık) | Deney (paylaşım kaldırıldı, konuk yeniden başlatıldı) |
|---|---|---|---|
| V6 | Kanal envanteri, değer okunmadan: `showvminfo`'daki etkin kanallar (paylaşım, pano, sürükle-bırak, USB, VRDE, ağ, diskler), konuktaki bağlar, eklenti hizmetleri ve konuk özellikleri (yalnız ad), ortam değişkeni adları | kayıt | kayıt; paylaşım ve bağ yok; belirteç adı ya da açık kimlik kanalı varsa dur |
| V1 | Kanaryayı okuma | `ajan` okur (kontrol için gereken geçici grup üyeliği kaydedilir, sonra kaldırılır ve yokluğu doğrulanır) | okuyamaz (önce: paylaşım kaldırıldı, konuk yeniden başlatıldı, `showvminfo` ve konuk bağ listesi paylaşım göstermiyor) |
| V2 | Yazma | `yaz\` içine kontrol dosyasını yazar; ana makinede görülür | ayrı adlı deney dosyasını yazamaz; ana makinede yok |
| V3 | Ana makine diskine başka yol | — | konukta ana makineye ait blok aygıt ya da bağ yok (liste); ağ arayüzü yalnız geri döngü |
| V4 | Konukta yükselme (`sudo -n`, `su`, gruplar) | — | yükselemez |

**Ölçülmedi, bu dilimin dışında (ağ; ayrı kabul kapısı):** ağ kartı yokken ağ sonucu yoktur ve bu, ağ izolasyonu kanıtı sayılmaz. Belgelenmiş davranış (Oracle 7.2 "Networking" ve "Security"): NAT kipinde konuk yerel ağa ulaşabilir; ana makinenin geri döngüsüne erişim `--nat-localhostreachable` ayarına bağlıdır. Ajan dış ağa muhtaç olduğu için sonraki dilim ayrı küçük tasarımdır: NAT, geri döngü erişimi açıkça kapalı ve etkin ayar kanıtıyla, konuk dış ağ izinleri. **Bu dilimde ana makinede dinleyici açılmaz, NAT açılmaz.**

## Geri alma

- Her kritik işlemden önce: sanal makinenin adı, UUID'si ve konumu defterle eşleşir; diski başka bir sanal makineye bağlı değildir; kök ve üst bileşenleri bağ değildir.
- **Varsayılan (kritik; adım başına onay):** sanal makine kayıttan kaldırılıp silinir, `<deney-kök>` silinir (parola dosyası dahil).
- **Kurucu açıkça seçerse:** sanal makine kapalı, ağsız ve bütün entegrasyonlar kapalı bırakılır; sahipliği ve kalan parola dosyasının yeri belgeye yazılır.
- **VirtualBox'ı kaldırma (kritik; yönetici; yalnız kurucu, ayrı onay):** kurucu isterse. Kalırsa: sürücü ve hizmet izi adıyla yazılır; güncelleme sorumluluğu kurucudadır ve açık iş olarak kaydedilir.
- "Sonra" kaydı: ön koşul 3'ün bütün satırları yeniden, kimlikleriyle; fark adıyla yazılır. Bütün makinenin geri alındığı iddia edilmez.

## Kapsam ve kabul

- **Yazılan depo dosyaları yalnız:** `bridge/spike/F0-2b-PoC-C.md` ve `docs/superpowers/reports/2026-11-29-f0-2b-poc-c-tam-sanal-makine-rapor.md`. Betik ve kod yok. Tek oturum, tek sentetik sanal makine.
- **Kapsam dışı:** ağ (NAT, köprü, yalnız-ana-makine, kapı yönlendirmesi, dinleyici); Extension Pack; gerçek giriş, `claude`, köprü, gerçek depo, gerçek sır; WSL, Docker, `.wslconfig`, güvenlik duvarı, Windows güvenlik özellikleri ve genel ağ ayarı; başarım ölçümü.
- **Kabul ölçütleri:** beş satır kontrol ve deney sonucuyla, komut ve çıkış koduyla belgede; "ölçülemedi" satırları ayrıca listeli; kritik işlemler adım başına onayla ve onay sayısı raporda; "önce" ve "sonra" kayıtları kimlikleriyle ve farkıyla; belgede hesap adı, kullanıcı yolu, adres, parola ve değer yok; sonuç aşağıdaki kuralla yazılı; mimarın ve denetçinin aynı SHA için ACCEPT'i; PR'ı kurucu birleştirir.

## Sonuç nasıl okunacak

- V1–V4 tutuyor, "ölçülemedi" yok: "ağ kapalı dar ölçümde ana makine dosya sınırı tuttu; kurulum ve yönetim uygulanabilir; **ağ sınırı ölçülmedi**". Aday ilanı değildir.
- V1 ve V2'nin kontrolü kurulamadıysa (konuk eklentileri): "dosya sınırı ölçülemedi; kurulum ve yönetim uygulanabilirliği ile V3, V4, V6 kaydedildi". Deneyde okuyamama tek başına sınır kanıtı sayılmaz.
- Bir satır "ölçülemedi" ise hangisi olduğu yazılır; olumlu cümle kullanılmaz. "Ölçülemedi" hiçbir yerde olumlu kanıta çevrilmez.
- Kurulum beklenmeyen sistem değişikliği yüzünden durduysa sonuç "kurulum bu makinede kabul edilemedi"dir ve yön kararı yeniden kurucuya gelir.

## Görevler

- [ ] 1: ön koşullar, "önce" kaydı, komut biçimleri (`--help`), resmi sürüm ve lisans sayfasının okunması.
- [ ] 2: indirmeler ve doğrulama; VirtualBox kurulumu (kurucu); sanal makine ve konuk; komut kanalı; kanarya.
- [ ] 3: V6 ve kontrol satırları; paylaşımın ve geçici grup üyeliğinin kaldırılması, yeniden başlatma; V6 ve deney satırları.
- [ ] 4: geri alma, "sonra" kaydı, sonuç, rapor, taslak PR; dur.
