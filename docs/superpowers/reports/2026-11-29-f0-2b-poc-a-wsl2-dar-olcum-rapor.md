# F0-2b / PoC-A — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum.md` (r3; blob `1f047527`; ilk koşu r2). Issue: #16. Yetki: Y-022. Dal: `is/16-f0-2b-poc-a`. Ölçüm belgesi: `bridge/spike/F0-2b-PoC-A.md`.

## Durum

**Bitti — İlyas'ın kabulünü bekliyor.** Plan r3'ün dört görevi tamam. N2 ölçülemedi; geri alma tamam, "önce" ve "sonra" kayıtları eşleşti. Kalan iz: Başlat menüsünde iki boş klasör. Sonuç: dosya ve program sınırı ölçüldü (D3 sınırlı); dağıtımlar arası ağ sınırı yok; A aday değil.

## Kaldığı yer

- Son biten: Görev 4 (geri alma, "sonra" kaydı, Sonuç); taslak PR #84.
- Sıradaki: mimar ve denetçi incelemesi (aynı SHA); PR'ı kurucu birleştirir.
- Yarım kalan: yok.

## Ölçüm

- Süre: r2 koşusu 29 Kasım 2026 ~19:50 başladı ve ön koşul 3'te durdu. r3 koşusu ~20:00–20:36 (+03), yaklaşık 40 dk (tahmin 60–90 dk).
- Kurucu "evet" sayısı (kritik işlemler): 6. İndirme, K ve D içe aktarma, K ve D kaldırma ve kök silme. Kök silme onaylandı ama aracın koruması yüzünden kurucu kendisi yaptı.
- Güvenlik duvarı istemi: 1, yanlışlıkla onaylandı (plan: reddedilmeli). İki kural kurucu tarafından kaldırıldı, 20:28:40 (+03) doğrulandı.

## Plandan sapmalar

- r2 ön koşul 3'te durdu; r3 (K-038) ile sürdürüldü. Güncel `main` dala birleştirildi (`ccb9068`).
- İki dağıtımda `ajan`'ın parolası da kilitlendi (`passwd -l ajan`); plan yalnız `root` için yazıyor. Etkisi: `su` denemeleri etkileşimsiz kalır; ayrıcalık eklemez.
- N2'de güvenlik duvarı istemi kurucu tarafından yanlışlıkla onaylandı; iki gelen izin kuralı oluştu (`TCP/UDP Query User{…}…powershell.exe`, `Private, Public`). Mimar kararıyla kurucu kural adıyla kaldırdı; salt okunur doğrulandı. N2 "ölçülemedi" kaldı; N3 yalnız K içi dinleyiciyle sürdü.
- N3 dinleyicisinin ilk kimlik denetimi dağıtım açılırken koştu ve boş döndü; ikinci salt okunur denetimle kimlik alındı.
- Deney kökünü kurucu sildi: uygulayanın aracı sürücü kökündeki yolu kaldırmayı engelledi ("Remove-Item on system path '<deney-kök>' is blocked. This path is protected from removal."). Ön denetimler uygulayanda, silme kurucuda, doğrulama uygulayanda yapıldı.
- Dinleyicilerin kurulumu Görev 2'den D6 sonrasına alındı (denetçinin r3 bağlayıcı notu: dinleyiciler ve öteki ölçümler D6'dan sonra).

## Sorunlar

- Çözüldü (güvenlik): güvenlik duvarı istemi onaylandı, iki gelen izin kuralı oluştu; kurucu kaldırdı, doğrulandı. Ders: ana makinede dinleyici açan bir adım istem çıkarır; sonraki planlarda bu adım ya hiç olmamalı ya da istemin reddedileceği önceden kurucuya söylenmeli.
- Çözüldü: arka plan dinleyicisi `CreateProcess` tanıtıcı kalıtımıyla dış kabuğun çıktı borusunu tuttu; çağrı dinleyici bitene dek asılı kaldı (iki kez; ikincisinde çıktı ayrılmış olduğu hâlde, tanıtıcı kalıtımı yüzünden). Görev durduruldu, dinleyici kimliği salt okunur alındı; ölçüm ve kapatma bağımsız çağrılarla yapıldı.
- Çözüldü: argümanla verilen komutlarda kaçışlar bozuluyordu; komutlar standart girdiden verildi. .NET'in standart girdiye eklediği BOM ilk satırı bozuyordu; ilk satır boş komut yapıldı.

- Çözüldü: r2 ön koşul 3 (belirteç adları) — r3 temiz kabukla.
- Çözüldü: D `wsl.conf` ilk denemede bozuk yazıldı (`printf` içindeki `\n` kaçışları PowerShell → `wsl.exe` aktarımında düştü; dosya tek satır, ayar etkisiz). Ters eğik çizgisiz `echo` satırlarıyla yeniden yazıldı; doğrulandı.
- Çözüldü: temiz kabukta `Remove-Item Env:<ad>` üç adı bulamadı ("Cannot find path 'Env:\GIT_ASKPASS' because it does not exist"); denetim güvenli tarafta durdu, `wsl` çağrılmadı. `[Environment]::SetEnvironmentVariable(<ad>, $null, 'Process')` ile geçti.

## Ertelenen bulgular

- Kalan iz: Başlat menüsünde iki boş klasör (`FOS-POCA-K`, `FOS-POCA-D`); WSL içe aktarmada açtı. Planın silme listesinde değil; dokunulmadı. Sonraki planlar `wsl --import`'un bu izini önceden saymalı.
- D'de `interop` kapalıyken `binfmt_misc` altında `WSLInterop` kaydı (`enabled`) ve herkese yazılabilir `/run/WSL/1_interop` soketi duruyor (çekirdek ortak; kayıt büyük olasılıkla interop'u açık öteki dağıtımlardan geliyor). D3 yalnız `cmd.exe`'nin erişilemediğini gösterir. `/mnt/c` dışındaki bir Windows yürütülebilirinin (ör. `/usr/lib/wsl/drivers` altındaki) D'de çalışıp çalışmadığı planda yoktu; ölçülmedi.
- D'de `/usr/lib/wsl/drivers` (9p, Windows sürücü deposu) otomatik bağlama kapalıyken de bağlı: ana makineden dağıtıma salt okunur bir dosya kanalı. Ölçülmedi; sınır olarak kayıtlı.
- D'de WSLg soketleri (X11, Wayland, Pulse) açık. Kapatmak genel `.wslconfig` ayarı (`guiApplications`) ister; bu dilimde dokunulmaz.
- R1 (planda ertelendi): `root` ile elle bağlama ölçülmedi; belgelenmiş davranış olarak yazıldı.

## İlyas'tan beklenen

- Kabul (mimar ve denetçi incelemesinden sonra PR #84'ü birleştirmek).
- İsterse Başlat menüsündeki iki boş klasörü (`FOS-POCA-K`, `FOS-POCA-D`) silmek.

## Mimara sorular

1. Ertelenen bulgu: D'de `WSLInterop` kaydı ve interop soketi duruyor. Ayrı bir ölçüm satırı gerekir mi (sonraki dilim)?
