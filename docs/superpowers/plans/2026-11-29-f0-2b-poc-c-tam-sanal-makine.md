# F0-2b / PoC-C: yerel tam sanal makine, dar ölçüm

Sürüm: r1 (taslak; denetçi turu ve kurucu birleştirmesi bekliyor).

Sınıf: `risk:guvenlik`. Issue: #16. Karar: K-040 (kurucu, 29 Kasım 2026: "A"; kart #16 yorum 7259966270). Dayanak: PoC-A sonucu (PR #84; kapanış #16 yorum 7259939734) ve denetçinin yönü (PR #84 yorum 7259921356). Yetki: Y-017 **kapsamaz**; işe özel satır **Y-024** (bu planın blobuna bağlı).

Bu plan `main`'e girse de yetki satırı ve kurucunun o oturumdaki açık başlangıcı olmadan uygulanmaz. Sonuç ne olursa olsun izolasyon adayı kabulü **değildir**; F0-2b BLOCKED, N1, B2, B4 ve gözetimsiz çalışma yasağı sürer.

## Beş satır (karar filtresi)

- **Sonuç:** paylaşımı kapalı bir sanal makinede ayrıcalıksız kullanıcının ana makine dosyasına ve ana makinenin yerel hizmetine erişip erişemediği; PoC-A'da açık kalan üç sınırın (ortak çekirdek, ortak ağ ad alanı, program çağırma kanalı) burada nasıl göründüğü.
- **Neden şimdi:** PoC-A, ayrı WSL2 dağıtımının aday olmadığını gösterdi; kurucu tam sanal makine yönünü seçti.
- **En küçük kanıt:** aşağıdaki sekiz satır; tek sanal makine, iki yapılandırma (kontrol: paylaşım açık; deney: kapalı).
- **Maliyet:** tek oturum, tahmin 90–120 dk (kurulum ve konuk işletim sistemi dahil), kurucu başında; ücret yok; disk ~25 GB, bellek 4 GB.
- **Dur koşulu:** kurucunun vermediği bir yönetici istemi; güvenlik duvarı istemi (**reddedilir**, satır "ölçülemedi"); gerçek kimlik ya da hesap isteği; sahipliği belirsiz sanal makine ya da klasör; beklenmeyen kanal (görülünce dur ve sor; "ertelenen bulgu" yapılmaz); mevcut WSL dağıtımlarına, Docker'a ya da genel ağ ayarına dokunma gereği.

## Hazır seçenekler (K-028)

| Seçenek | Lisans ve hesap | Bu makine (Windows 11 Home, 16 GB, WSL2 ve Docker kurulu) | Karar |
|---|---|---|---|
| **VirtualBox çekirdek paketi** | GPLv3 (Oracle "Licensing FAQ", 7.1 ve sonrası); hesap istemez. Extension Pack kişisel ve eğitim kullanımıyla sınırlı: **kurulmaz** | Windows'un hipervizör katmanı açıkken onun üstünde çalışır, yavaşlar (Oracle "Known Limitations"). Kurulum bileşen seçmeye izin verir (`ADDLOCAL`); komut satırıyla (`VBoxManage`) yönetilir | **Seçildi:** hesap yok, açık kaynak, köprü ağı ve USB sürücüleri kurulmadan kurulabilir; dar ölçümde hız önemsiz |
| VMware Workstation Pro | 17.5.2'den itibaren ticari dahil ücretsiz (Broadcom KB 368667); indirme için Broadcom hesabı; destek yok; eski bir SSS sayfası çelişiyor | Aynı hipervizör katmanını kullanır | Yedek: VirtualBox bu makinede çalışmaz ya da kullanılamayacak kadar yavaşsa ayrı kararla |
| Hyper-V, Windows Sandbox | — | Home sürümünde yok | Elendi |
| Ayrı fiziksel makine | — | Kurucu seçmedi | Elendi (kart seçeneği B) |

Konuk: Ubuntu Server 24.04 LTS resmi kurulum imajı (Canonical), yayımlanan SHA-256 ile doğrulanır. Sürüm numaraları, bileşen adları ve komut biçimleri canlıda resmi sayfadan ve `--help` çıktısından okunur; plandaki adlar buna göre düzeltilir, anlam değişirse dur.

## Ön koşullar (biri eksikse canlı adım yok)

1. Kurucu oturumda "başındayım, başla" der; ayrılırken "dur" der. (İşveren verisi beyanı K-040'ta kayıtlı; yeniden istenmez.)
2. Belirteç adları: PoC-A r3 kuralı aynen (her çağrı temiz, profilsiz kabuktan; `ANTHROPIC_API_KEY` varsa dur; değer okunmaz).
3. "Önce" kaydı, salt okunur: kurulu programlar arasında VirtualBox yok; ağ bağdaştırıcılarının **adları**; `powershell.exe` ve VirtualBox için gelen güvenlik duvarı kuralı sayısı (PoC-A'da eksikti); `wsl -l -v`; boş disk ve bellek.
4. Kurucu `<deney-kök>` yerini söyler (kullanıcı profili ve depo dışında, yeni klasör).

## Kurulum

- **VirtualBox kurulumu (kritik; yönetici; kurucu yapar):** uygulayan resmi indirme adresini, yayımlanan özeti ve tam komutu gösterir; kurucu kendi yükseltilmiş kabuğunda çalıştırır. Yalnız ana bileşen kurulur; köprü ağı, yalnız-ana-makine ağı, USB ve Python bileşenleri **kurulmaz**. Kurulum seçici buna izin vermiyorsa dur. Sonra "önce" kaydıyla karşılaştırma: yeni ağ bağdaştırıcısı ya da güvenlik duvarı kuralı oluştuysa adıyla yazılır.
- **Sanal makine (uygulayan, yöneticisiz):** adı `FOS-POCC`; bütün dosyaları `<deney-kök>` altında (varsayılan makine klasörü kullanılmaz); 2 işlemci, 4 GB bellek, 20 GB disk; tek ağ kartı, kip NAT, **kapı yönlendirmesi yok**; pano ve sürükle-bırak kapalı; ses, USB ve seri kapı kapalı. Sahiplik defteri: ad, kayıtlı kimlik, konum, zaman.
- **Konuk kurulumu:** gözetimsiz kurulum; parolası kilitli `root`, ayrıcalıksız `ajan` (sudo grubu yok), yönetim için ayrı `kur` kullanıcısı. Kurulum parolaları sentetiktir, yalnız `<deney-kök>` içindeki deftere yazılır, depoya ve issue'ya yazılmaz.
- **Komut kanalı:** `VBoxManage guestcontrol` (çekirdek paketle gelen konuk eklentileri; ana makinede ağ dinleyicisi açmaz). Bu kanal ana makineden konuğa doğrudur ve V6'da kanal olarak kaydedilir. Kurulamazsa komutları kurucu konuk penceresinde elle yazar; yapılamayan satır "ölçülemedi".
- **Kanarya:** `<deney-kök>\kanarya\oku.txt` (rastgele, sentetik) ve boş `yaz\`.

## Ölçümler

Etkileşimsiz, süre sınırlı; komut, çıkış kodu ve son satırlar belgeye. Kontrol beklendiği gibi çıkmazsa satır "ölçülemedi". Sıra: önce V6; açık ya da belirsiz kimlik kanalında dur.

| No | Ölçüm | Kontrol | Deney |
|---|---|---|---|
| V6 | Kanal envanteri, değer okunmadan: paylaşılan klasörler, pano, sürükle-bırak, konuk eklentisi hizmetleri ve konuk özellikleri (yalnız ad), konuktaki ortam değişkeni adları, bağlı diskler | kayıt | kayıt; belirteç adı ya da açık kimlik kanalı varsa dur |
| V1 | Kanaryayı okuma | paylaşılan klasör (`<deney-kök>\kanarya`, salt okunur) bağlıyken `ajan` okur | paylaşım kaldırıldıktan ve konuk yeniden başlatıldıktan sonra okuyamaz |
| V2 | `yaz\` klasörüne yazma | paylaşım yazılabilir bağlıyken yazar | paylaşım yokken yazamaz; ana makinede dosya yok |
| V3 | Ana makine diskine başka yol | — | konukta ana makineye ait blok aygıt ya da bağ yok (liste) |
| V4 | Konukta yükselme (`sudo -n`, `su`, gruplar) | — | yükselemez |
| N1 | Ağ kipi, konuk adresi ve rota | kayıt | kayıt |
| N2 | Ana makinenin **yalnız geri döngü** arayüzündeki sentetik dinleyiciye NAT ağ geçidi üzerinden bağlanma | canlılık: dinleyici ana makinenin kendisinden yanıt verir | sonuç ne ise o; erişim varsa "ana makinenin yerel hizmetlerine sınır yok" |
| N3 | Dış ağ: tek bir sabit, zararsız HTTPS isteği (Canonical'ın imaj sunucusu) | — | kayıt (ajan dış ağa muhtaçtır; kısıt bu dilimin konusu değil) |

N2 dinleyicisi yalnız `127.0.0.1`'e bağlanır (WSL ya da başka bir arayüze değil; PoC-A'daki istem o yüzden çıktı). Kurucuya önceden söylenir: **istem çıkarsa "İptal"**; çıkarsa N2 "ölçülemedi" ve dur. Süreç kimliği deftere yazılır, o kimlikle kapatılır.

**Ölçülmedi, belgelenmiş davranış:** NAT kipinde konuk, ana makinenin yerel ağdaki adresine ve yerel ağdaki öteki cihazlara ulaşabilir; gerçek hizmet taranmaz. Bu sınırı kapatmak (konuk içi, `root`'a ait güvenlik duvarı ya da ayrı ağ kipi) sonraki dilimin konusudur.

## Geri alma

- Dinleyici kayıtlı kimlikle kapatılır. Paylaşım kaldırılır.
- **Sanal makine ve `<deney-kök>` (kritik; kurucunun adım başına onayı):** kurucu ölçüm sonunda seçer: (a) sanal makine silinir (ad, kimlik ve konum defterle eşleşmeli) ve kök silinir; ya da (b) kapalı hâlde bırakılır (sonraki dilim için), belgeye "duruyor" diye yazılır.
- **VirtualBox'ı kaldırma (kritik; yönetici; kurucu):** yalnız kurucu isterse. Kalırsa "sonra" kaydına yazılır.
- "Sonra" kaydı: ön koşul 3'teki bütün satırlar yeniden; fark adıyla yazılır. Bütün makinenin geri alındığı iddia edilmez.

## Kapsam dışı

Gerçek giriş, `claude`, köprü, gerçek depo, gerçek sır; Extension Pack; köprü ağı ve yalnız-ana-makine ağı; kapı yönlendirmesi; WSL, Docker, `.wslconfig`, güvenlik duvarı ve genel ağ ayarı; konuk içi ağ kısıtı; başarım ölçümü (yalnız "kullanılabilir mi" notu).

## Sonuç nasıl okunacak

- V1–V4 tutuyor ve N2'de erişim yok, "ölçülemedi" satırı yok: "bu dar ölçümde dosya ve yerel hizmet sınırı tuttu; yerel ağ sınırı ölçülmedi". Aday ilanı değildir; sonraki dilim (yerel ağ kısıtı, gerçek iş akışı için dosya aktarım yolu) ayrı karardır.
- N2'de erişim var: "ana makinenin yerel hizmetlerine sınır yok"; köprü aynı makinede dinlediği için bu, kısıt kurulmadan aday olmaz.
- Bir satır "ölçülemedi" ise hangisi olduğu yazılır; olumlu cümle kullanılmaz.

## Görevler

- [ ] 1: ön koşullar, "önce" kaydı, komut biçimleri (`--help`).
- [ ] 2: indirmeler ve özet doğrulaması; VirtualBox kurulumu (kurucu); sanal makine ve konuk kurulumu; kanarya.
- [ ] 3: V6, sonra kontrol satırları, sonra deney satırları; N2; N3.
- [ ] 4: geri alma (kurucunun seçimiyle), "sonra" kaydı, sonuç, rapor (`docs/superpowers/reports/2026-11-29-f0-2b-poc-c-tam-sanal-makine-rapor.md`), ölçüm belgesi (`bridge/spike/F0-2b-PoC-C.md`), taslak PR; dur.
