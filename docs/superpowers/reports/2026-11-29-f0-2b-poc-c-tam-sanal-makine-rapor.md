# F0-2b / PoC-C (tam sanal makine, dar ölçüm) — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-c-tam-sanal-makine.md` (r3, blob `c616bcd5`). Issue #16. Yetki Y-024. Dal `is/16-f0-2b-poc-c` (`main` `ff32eba`'dan). Ölçüm belgesi: `bridge/spike/F0-2b-PoC-C.md`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar ve denetçi incelemesi, aynı SHA).

## Kaldığı yer

Görev 1–4 bitti. Görev 3, V6 (kontrol) envanterindeki beklenmeyen kanalda durdu (CHALLENGE #16 yorum 7261948343); mimar deney satırlarını kapattı ve geri almayı istedi (#16 yorum 7261996944). Geri alma tamam: paylaşım kaldırıldı, `FOS-POCC` ve `<deney-kök>` silindi, VirtualBox kurucu tarafından kaldırıldı; "sonra" kaydı "önce" ile aynı (fark 0). Yarım iş yok; çalışan süreç yok.

## Sonuç

VirtualBox 7.2.22 kurulumu ve ağ kartsız konuk açılışı mümkün. Dosya sınırı ölçülemedi (V1/V2 kontrolü kurulamadı). Ağ ölçülmedi. Beklenmeyen kanal gözlendi: eklentisiz `vboxguest`, konukta root'a açık. Aday değil.

Ölçülemedi / ölçülmedi: V1 ve V2 (kontrol ve deney), V3, V4, V6 (deney); ağ. F0-2b BLOCKED sürer.

## Plandan sapmalar

- **Deney satırları yapılmadı:** mimarın kararıyla (yorum 7261996944) V6 (deney), V1–V4 kapandı; geri almaya geçildi.
- **Sentetik parola olayı (sapma):** sentetik `kur` parolasının parçaları, giriş istemi doğrulanmadan gönderilen tuşlar yüzünden üç ekran görüntüsünde göründü; görüntüler 23:13'te, kalan her şey `<deney-kök>` ile 23:24:59'da silindi. Parola başka yerde kullanılmıyor; gerçek kimlik sızıntısı kanıtı yok.
- **Komut kanalı:** `<deney-kök>` kalıtımla `Authenticated Users: Modify` taşıyor; parola dosyası şartı sağlanmıyor ve ACL değiştirilmedi (Y-024; denetçi sınırı). `guestcontrol` kullanılmıyor, konsol yedeği kullanılıyor; V1 ve V2 "ölçülemedi". Bu, planın öngördüğü yol; konuk eklentileri kurulmadı.

## Sorunlar

- **Çözüldü:** ilk oluşturma denemesinde yardımcı fonksiyonun adı `R` idi; PowerShell'de `R` yerleşik takma addır (`Invoke-History`) ve fonksiyonun önüne geçti. Hiçbir `VBoxManage` adımı çalışmadı, çağrı takıldı ve durduruldu; sanal makine ve disk oluşmadı (doğrulandı). Fonksiyon `Invoke-Vb` adıyla yeniden yazıldı, hedef yeniden doğrulandı, ikinci deneme temiz geçti. Parola dosyası ilk denemede oluşmuştu; yeniden üretilmedi.
- **Açık kalan (çözülmedi; makine silindi):** kurulan sistemin ilk açılışında konsol ~2 dk "Begin: Loading essential drivers" ekranında kaldı; Enter gönderilince ~170. saniyede çekirdek hata izi (`do_syscall_64`, `entry_SYSCALL_64_after_hwframe`, `RIP: 0033:…`; kullanıcı alanından gelen bir çağrıda) görüldü. İzin başı (uyarı türü) ekrandan kaydığı için okunamadı. Olası neden (doğrulanmadı): Windows hipervizör katmanı üzerinde (NEM) çalışma. İkinci ve üçüncü açılışta iz görülmedi. Ekran görüntüleri `<deney-kök>` ile silindi.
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
| 5 | `FOS-POCC`'nin silinmesi | kurucu "Evet, 5 ve 6" (23:24); onaydan sonra yeniden doğrulandı |
| 6 | `<deney-kök>`'ün silinmesi | aynı ileti, adım ayrı gösterildi; onaydan sonra yeniden doğrulandı |
| 7 | VirtualBox'ın kaldırılması (kurucu, kendi yükseltilmiş kabuğunda) | kurucu kaldırdı ("kaldırdım kontrol et") |

Toplam: 5 kurucu onayı (1, 2, 4, 5, 6; 1–2 ve 5–6 birer iletide, her adım ayrı gösterildi), 2 kurucu yönetici işlemi (3, 7). Güvenlik duvarı ya da başka istem: kurucu bildirmedi.

## İlyas'tan beklenen

Kabul. Kalan iz (`Program Files\Oracle` boş klasörü, profilde `.VirtualBox\VBoxSVC.log`) isterse elle silinebilir.

## Mimara sorular

Yanıtlandı (yorum 7261996944). Yeni soru yok. Sonraki dilim için not: Ubuntu çekirdeğinin eklentisiz `vboxguest` sürücüsü, VirtualBox kullanan her yeni planın kanal envanterine girmeli.
