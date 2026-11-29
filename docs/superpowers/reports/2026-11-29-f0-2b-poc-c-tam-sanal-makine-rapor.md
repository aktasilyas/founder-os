# F0-2b / PoC-C (tam sanal makine, dar ölçüm) — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-c-tam-sanal-makine.md` (r3, blob `c616bcd5`). Issue #16. Yetki Y-024. Dal `is/16-f0-2b-poc-c` (`main` `ff32eba`'dan). Ölçüm belgesi: `bridge/spike/F0-2b-PoC-C.md`.

## Durum

Sürüyor — ara (kurucu ~15 dk ayrılıyor; 22:33). Canlı adım yok; kurucunun yeniden "başındayım, başla" sözünü bekliyor.

## Kaldığı yer

Görev 1 bitti (`0ad27aa`). Görev 2 sürüyor: indirmeler, VirtualBox kurulumu, `FOS-POCC`'nin oluşturulması ve gözetimsiz kurulum bitti (~5 dk; disk bölümlendi, makine diskten açıldı). Açılışta konuk çekirdeği ~170. saniyede hata izi bastı (aşağıda Sorunlar); kurucu ayrılacağı için `FOS-POCC` 22:32:50'de `poweroff` ile kapatıldı (`VMState=poweroff`). Sıradaki: kurucu dönünce konuğu yeniden açıp hata izinin başını okumak; tekrarlıyorsa dur ve sor. Yarım iş yok; çalışan süreç bırakılmadı.

## Plandan sapmalar

- **Komut kanalı:** `<deney-kök>` kalıtımla `Authenticated Users: Modify` taşıyor; parola dosyası şartı sağlanmıyor ve ACL değiştirilmedi (Y-024; denetçi sınırı). `guestcontrol` kullanılmıyor, konsol yedeği kullanılıyor; V1 ve V2 "ölçülemedi" olacak. Bu, planın öngördüğü yol; konuk eklentileri kurulmadı.

## Sorunlar

- **Çözüldü:** ilk oluşturma denemesinde yardımcı fonksiyonun adı `R` idi; PowerShell'de `R` yerleşik takma addır (`Invoke-History`) ve fonksiyonun önüne geçti. Hiçbir `VBoxManage` adımı çalışmadı, çağrı takıldı ve durduruldu; sanal makine ve disk oluşmadı (doğrulandı). Fonksiyon `Invoke-Vb` adıyla yeniden yazıldı, hedef yeniden doğrulandı, ikinci deneme temiz geçti. Parola dosyası ilk denemede oluşmuştu; yeniden üretilmedi.
- **Açık:** kurulan sistemin ilk açılışında konsol ~2 dk "Begin: Loading essential drivers" ekranında kaldı; Enter gönderilince ~170. saniyede çekirdek hata izi (`do_syscall_64`, `entry_SYSCALL_64_after_hwframe`, `RIP: 0033:…`; kullanıcı alanından gelen bir çağrıda) görüldü. İzin başı (uyarı türü) ekrandan kaydığı için okunamadı. Olası neden (doğrulanmadı): Windows hipervizör katmanı üzerinde (NEM) çalışma. Ekran görüntüleri `<deney-kök>\ekran\`.
- **Kalan iz:** değişkensiz bir yardım çağrısı profilde `.VirtualBox\VBoxSVC.log` bıraktı.

## Ertelenen bulgular

Yok.

## Kritik işlem onayları

| # | İşlem | Onay |
|---|---|---|
| 1 | Kurulum paketinin indirilmesi | kurucu "Evet, 1 ve 2" (22:10) |
| 2 | Konuk imajının indirilmesi | aynı ileti; adım adı ayrı ayrı gösterildi |
| 3 | VirtualBox kurulumu (kurucu, kendi yükseltilmiş kabuğunda) | kurucu çalıştırdı ("kuruldu galiba") |
| 4 | `FOS-POCC`'nin oluşturulması ve gözetimsiz kurulumun başlatılması | kurucu "Evet, 4" (22:20) |

## İlyas'tan beklenen

Başında kalması; sonraki kritik adımlar (silme, isterse VirtualBox kaldırma) için onay.

## Mimara sorular

Yok.
