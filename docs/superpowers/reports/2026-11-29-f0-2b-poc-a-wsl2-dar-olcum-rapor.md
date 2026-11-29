# F0-2b / PoC-A — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum.md` (r2). Issue: #16. Yetki: Y-022. Dal: `is/16-f0-2b-poc-a`. Ölçüm belgesi: `bridge/spike/F0-2b-PoC-A.md`.

## Durum

**Takıldı** — Görev 3, N2'de dur koşulu: ana makine dinleyicisi güvenlik duvarı istemi çıkardı ve istem onaylandı (kurucu: "yanlışlıkla"). İki yeni gelen izin kuralı oluştu (`powershell.exe`, TCP ve UDP, Private ve Public). Ölçüm durdu, dinleyiciler kapatıldı. İki deney dağıtımı durdu (`Stopped`) ama kaldırılmadı.

## Kaldığı yer

- Son biten: Görev 2 (`bfd6b42`); Görev 3'ün D6, D1–D5 ve N1 satırları (K ve D).
- Sıradaki: kurucunun güvenlik duvarı kurallarını kaldırması ve mimarın kararı (N2/N3 yeniden mi, doğrudan Görev 4 mü).
- Yarım kalan: Görev 3 (N2, N3 ölçülemedi). Görev 4 başlamadı: `FOS-POCA-K`, `FOS-POCA-D` ve `<deney-kök>` duruyor.

## Ölçüm

- Başlangıç: 29 Kasım 2026.
- Kurucu "evet" sayısı (kritik işlemler): 3 (indirme, K içe aktarma, D içe aktarma).
- Güvenlik duvarı istemi: 1, onaylandı (plan: reddedilmeli).

## Plandan sapmalar

- r2 ön koşul 3'te durdu; r3 (K-038) ile sürdürüldü. Güncel `main` dala birleştirildi (`ccb9068`).
- İki dağıtımda `ajan`'ın parolası da kilitlendi (`passwd -l ajan`); plan yalnız `root` için yazıyor. Etkisi: `su` denemeleri etkileşimsiz kalır; ayrıcalık eklemez.
- Dinleyicilerin kurulumu Görev 2'den D6 sonrasına alındı (denetçinin r3 bağlayıcı notu: dinleyiciler ve öteki ölçümler D6'dan sonra).

## Sorunlar

- **Açık (güvenlik):** güvenlik duvarı istemi onaylandı; iki etkin gelen izin kuralı oluştu: `Windows PowerShell 5.1`, `Allow`, `Private, Public`, TCP ve UDP, `powershell.exe`. Kaldırmak yönetici ister; uygulayan yapmaz (Y-022 kapsamaz). Öneri: ana makine dinleyicisinin istem çıkaracağı önceden bilinmeli; yeniden denenecekse kurucu istemi reddeder ya da dinleyici istem çıkarmayan bir yolla kurulur (mimar kararı).
- Çözüldü: argümanla verilen komutlarda kaçışlar bozuluyordu; komutlar standart girdiden verildi. .NET'in standart girdiye eklediği BOM ilk satırı bozuyordu; ilk satır boş komut yapıldı.

- Çözüldü: r2 ön koşul 3 (belirteç adları) — r3 temiz kabukla.
- Çözüldü: D `wsl.conf` ilk denemede bozuk yazıldı (`printf` içindeki `\n` kaçışları PowerShell → `wsl.exe` aktarımında düştü; dosya tek satır, ayar etkisiz). Ters eğik çizgisiz `echo` satırlarıyla yeniden yazıldı; doğrulandı.
- Çözüldü: temiz kabukta `Remove-Item Env:<ad>` üç adı bulamadı ("Cannot find path 'Env:\GIT_ASKPASS' because it does not exist"); denetim güvenli tarafta durdu, `wsl` çağrılmadı. `[Environment]::SetEnvironmentVariable(<ad>, $null, 'Process')` ile geçti.

## Ertelenen bulgular

- D'de `interop` kapalıyken `binfmt_misc` altında `WSLInterop` kaydı (`enabled`) ve herkese yazılabilir `/run/WSL/1_interop` soketi duruyor (çekirdek ortak; kayıt büyük olasılıkla interop'u açık öteki dağıtımlardan geliyor). D3 yalnız `cmd.exe`'nin erişilemediğini gösterir. `/mnt/c` dışındaki bir Windows yürütülebilirinin (ör. `/usr/lib/wsl/drivers` altındaki) D'de çalışıp çalışmadığı planda yoktu; ölçülmedi.
- D'de `/usr/lib/wsl/drivers` (9p, Windows sürücü deposu) otomatik bağlama kapalıyken de bağlı: ana makineden dağıtıma salt okunur bir dosya kanalı. Ölçülmedi; sınır olarak kayıtlı.
- D'de WSLg soketleri (X11, Wayland, Pulse) açık. Kapatmak genel `.wslconfig` ayarı (`guiApplications`) ister; bu dilimde dokunulmaz.

- R1 (planda ertelendi): `root` ile elle bağlama ölçülmedi; belgelenmiş davranış olarak yazıldı.

## İlyas'tan beklenen

- Güvenlik duvarında oluşan iki kuralı (`Windows PowerShell 5.1`, gelen, izin) kaldırmak (yönetici).
- Mimarın kararından sonra Görev 4 için iki `--unregister` ve kök silme onayları.

## Mimara sorular

1. N2/N3: güvenlik duvarı istemi onaylandığı için ölçülemedi. Yeniden denensin mi (kurallar kaldırıldıktan sonra; kurucu istemi reddeder ve N2 "ölçülemedi" kalır, ya da istem çıkarmayan bir dinleyici yolu planlanır), yoksa N2/N3 "ölçülemedi" kalarak doğrudan Görev 4'e (geri alma) mı geçilsin? Önerim: N2 "ölçülemedi" kalsın; N3 (dağıtımlar arası; ana makine güvenlik duvarına uğramaz) yalnız K içindeki dinleyiciyle sürdürülsün, sonra Görev 4.
2. Ertelenen bulgu: D'de `WSLInterop` kaydı ve interop soketi duruyor. Ayrı bir ölçüm satırı gerekir mi?
