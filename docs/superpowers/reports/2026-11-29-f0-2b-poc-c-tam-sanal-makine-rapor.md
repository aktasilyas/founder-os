# F0-2b / PoC-C (tam sanal makine, dar ölçüm) — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-c-tam-sanal-makine.md` (r3, blob `c616bcd5`). Issue #16. Yetki Y-024. Dal `is/16-f0-2b-poc-c` (`main` `ff32eba`'dan). Ölçüm belgesi: `bridge/spike/F0-2b-PoC-C.md`.

## Durum

Takıldı — V6 (kontrol) envanterinde beklenmeyen kanal: Ubuntu çekirdeğinin kendi `vboxguest` sürücüsü eklentisiz yüklü, `vboxsf` hazır. Planın dur kuralı gereği durdu; mimarın ve kurucunun kararını bekliyor.

## Kaldığı yer

Görev 1 bitti (`0ad27aa`). Görev 2 bitti: indirmeler, VirtualBox kurulumu, `FOS-POCC`, gözetimsiz kurulum, konsoldan `root` kilidi ve `ajan`, kanarya. Görev 3 başladı: kontrol paylaşımı eklendi, V6 (kontrol) alındı ve beklenmeyen kanal görüldü; durdu. `FOS-POCC` kapalı (`poweroff`, 23:14:55), paylaşım tanımı yerinde. Yarım iş yok; çalışan süreç yok. Sıradaki (karara bağlı): ya kanal sınır olarak kaydedilip paylaşım kaldırılır ve deney satırları (V6, V1 ve V2 deney tarafı, V3, V4) sürer, ya da plan güncellenir.

## Plandan sapmalar

- **Komut kanalı:** `<deney-kök>` kalıtımla `Authenticated Users: Modify` taşıyor; parola dosyası şartı sağlanmıyor ve ACL değiştirilmedi (Y-024; denetçi sınırı). `guestcontrol` kullanılmıyor, konsol yedeği kullanılıyor; V1 ve V2 "ölçülemedi" olacak. Bu, planın öngördüğü yol; konuk eklentileri kurulmadı.

## Sorunlar

- **Çözüldü:** ilk oluşturma denemesinde yardımcı fonksiyonun adı `R` idi; PowerShell'de `R` yerleşik takma addır (`Invoke-History`) ve fonksiyonun önüne geçti. Hiçbir `VBoxManage` adımı çalışmadı, çağrı takıldı ve durduruldu; sanal makine ve disk oluşmadı (doğrulandı). Fonksiyon `Invoke-Vb` adıyla yeniden yazıldı, hedef yeniden doğrulandı, ikinci deneme temiz geçti. Parola dosyası ilk denemede oluşmuştu; yeniden üretilmedi.
- **Açık:** kurulan sistemin ilk açılışında konsol ~2 dk "Begin: Loading essential drivers" ekranında kaldı; Enter gönderilince ~170. saniyede çekirdek hata izi (`do_syscall_64`, `entry_SYSCALL_64_after_hwframe`, `RIP: 0033:…`; kullanıcı alanından gelen bir çağrıda) görüldü. İzin başı (uyarı türü) ekrandan kaydığı için okunamadı. Olası neden (doğrulanmadı): Windows hipervizör katmanı üzerinde (NEM) çalışma. Ekran görüntüleri `<deney-kök>\ekran\`.
- **Hata (benim):** kontrol açılışı ikinci açılıştan uzun sürdü; giriş istemini görmeden süreye dayalı bekledim (150 s) ve tuş girdileri açılış konsoluna düştü. Konsol girdiyi yansıttığı için **sentetik `kur` parolasının parçaları üç ekran görüntüsünde göründü** (`<deney-kök>\ekran\`). Getty açılınca bekleyen girdi temizlendi; hiçbir komut çalışmadı. Üç görüntü silindi (23:13). Parola yalnız bu ağsız, atılabilir konuk için üretilmiş, başka yerde kullanılmıyor; depoya, issue'ya ve günlüğe yazılmadı. Ders: her girdi öncesi giriş istemi ekran görüntüsüyle doğrulanır (sonraki adımlarda uygulandı).
- **Not:** `sudo poweroff` önbellekteki `sudo` hakkıyla parolasız çalıştı; ardından gönderilecek parola dosyası makine kapandığı için gönderilemedi (`keyboardputfile` hata verdi), hiçbir yere yazılmadı.
- **Kalan iz:** değişkensiz bir yardım çağrısı profilde `.VirtualBox\VBoxSVC.log` bıraktı.

## Ertelenen bulgular

Yok (beklenmeyen kanal ertelenmedi; dur ve sor).

## Kritik işlem onayları

| # | İşlem | Onay |
|---|---|---|
| 1 | Kurulum paketinin indirilmesi | kurucu "Evet, 1 ve 2" (22:10) |
| 2 | Konuk imajının indirilmesi | aynı ileti; adım adı ayrı ayrı gösterildi |
| 3 | VirtualBox kurulumu (kurucu, kendi yükseltilmiş kabuğunda) | kurucu çalıştırdı ("kuruldu galiba") |
| 4 | `FOS-POCC`'nin oluşturulması ve gözetimsiz kurulumun başlatılması | kurucu "Evet, 4" (22:20) |

## İlyas'tan beklenen

Beklenmeyen kanal için karar (mimarla); sonra kalan adımlar ve silme onayları.

## Mimara sorular

1. **Beklenmeyen kanal:** Ubuntu 24.04 çekirdeğinde `vboxguest` eklentisiz yükleniyor (`/dev/vboxguest`, `/dev/vboxuser`, `0600 root`), `vboxsf` hazır. Kanal sınır olarak kaydedilip deney (paylaşım kaldırılmış, yeniden başlatılmış) satırları sürsün mü? Deneyde `vboxguest`'in yine yüklü olması beklenir; paylaşım yokken bu kanaldan dosya erişimi olmamalı, ama bu denenmeyecek.
2. **V1/V2 kontrolü:** eklentisiz `vboxsf` ile `kur` (sudo) olarak kontrol paylaşımını bağlamak V1/V2 kontrolünü kurabilir. Plan konsol yedeğini V1/V2 için kapatıyor; bu bir plan değişikliği olur. İstenmiyorsa V1/V2 "ölçülemedi" kalır.
3. İstenirse deneyde ek satır: `vboxguest`'in kara listeye alınmasıyla kanalın kapatılabildiği (sonraki dilim için).
