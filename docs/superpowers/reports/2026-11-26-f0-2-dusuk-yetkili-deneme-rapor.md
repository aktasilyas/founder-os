# F0-2 düşük yetkili yürütme denemesi — rapor

Plan: `docs/superpowers/plans/2026-11-26-f0-2-dusuk-yetkili-deneme.md` (r2). Issue #7. Dal: `is/7-f0-2-deneme`. Bulgular: `bridge/spike/F0-2.md`.

## Durum
Sürüyor — Görev 3, kurucu başında. Step 1–3 bitti. Step 4 S9'u bekliyor (betikte; mimarın yeniden ACCEPT'i gerekiyor). Step 5 ve 6 sürüyor.

## Kaldığı yer
- Son biten adım: Görev 3 Step 3 (`fos-ajan` ile `claude -p` çıkış 0). Öncesi: Step 2 `834392e`, `.ssh` satırı `f011cb4`, Z1–Z5 `19ea33a`, Görev 2 `456f7df`, Görev 1 `d20535d`.
- Sıradaki: Step 5 (kurucu `F0Probe logon`), Step 6; S9 ACCEPT'ten sonra kurucu S9 → kopyalar → Step 4.
- Yarım kalan iş: Step 4 (S8 altında Flutter'ın PowerShell betiği çalışmadı; yorum 7195082755, karar 7195126337). Sistemde duranlar: S1, S2 (`fos-ajan`'da `claude` ve giriş), S3, S8. Kanaryalar yerinde (9 + gerçek `AppData\Local\FounderOS`); Step 9'da silinir. `calisma\` altında eski SDK ve proje kopyaları (Step 9'da kurucunun kararıyla silinir). Arkada süreç yok.
- Dur kuralı kararı: yorum 7194657190 (sürdür; `.ssh` anahtarı ACL çözümlemesiyle `ret`, sahip kurucu). Denetçiye `F0-2/DUR-1` soruldu.

### Görev 3 bulguları (F0-2b girdisi; mimar yorum 7195126337)
- **B1.** Kurucunun kopyaladığı SDK'nın sahibi kurucu olduğu için ajan hesabının git'i "dubious ownership" veriyor. Seçenekler: SDK'yı ajan hesabı kopyalar ya da süreç düzeyinde `safe.directory`.
- **B2.** Ajan hesabı için üst klasöre konan bir Deny (S8), PowerShell tabanlı araçları (Flutter'ın başlatma betiği, `Push-Location`) bozuyor; .NET ve doğrudan Win32 çağrıları etkilenmiyor. `ProjectsRoot` için kalıcı çözüm Deny değil, ACL düzeltmesi ve ayrı bir çalışma kökü olmalı.
- **B3.** Claude masaüstü uygulaması (MSIX) `AppData\Local\FounderOS`'u sanallaştırıyor; uygulamanın içinden ve dışından başlatılan köprü farklı `bridge.db` açar (issue girdi 7'nin olası açıklaması).

### S9 (sistem paketi, defter satırı mimar tarafından eklendi)
- `f02-sistem.ps1 -Bolum S9`: ön denetim (`C:\FOS-F02` yok; S1 ad, SID, işaret; S3a). Niyet oluşturmadan önce. Klasör `[IO.Directory]::CreateDirectory(yol, DirectorySecurity)` ile ACL'iyle tek adımda (kalıtımsız; kurucu, SYSTEM, Administrators FullControl; `fos-ajan` Modify CI/OI). İşaret dosyası `[IO.File]::Create(yol, 4096, None, FileSecurity)` ile ACL'iyle tek adımda (kalıtımsız; `fos-ajan`'a kapalı). Doğrulama: kalıtım kesik, tek `fos-ajan` Allow kuralı, işaret dosyasında beklenmeyen hesap yok, kayıt ACL'i yerinde.
- `f02-geri-al.ps1` (`calisma-koku`): işaret dosyası kayıtla tutarsa yalnız o SID'in açık kuralları kaldırılır; klasör silme komutu yalnız ekrana yazılır. `-Denetim`e S9 satırı.
- Ayrıştırıcı 0 hata; iki .NET aşırı yüklemesinin Windows PowerShell 5.1'de var olduğu doğrulandı. Çalıştırılmadı.

### Görev 3 (sürüyor)
- Step 1: kurucu S3a, S1, S3b, S8'i yönetici terminalinde çalıştırdı; doğrulama `F0-2.md`'de.
- Ön hazırlık: F0Probe `access`, `logon` kipleri ve `addr` için hesap sınıfı (`Hesap.cs`); `arac\` altına yayım; 29 hedef; 9 kanarya. Derleme `-warnaserror` 0 uyarı, biçim temiz.
- Step 2: `calisma\` ve `arac\` okuması dışındaki her satır okuma ve yazmada `ret` (kod 5); `fos-ajan` ortamında `Bridge__`, `ANTHROPIC`, `CLAUDE_CODE` önekli ad 0. `ProjectsRoot` ve `C:\FounderOS` kökü sonuçları S8 ile alındı; varsayılan ACL güvensiz.
- Bulgu: Claude masaüstü uygulaması (MSIX) `AppData\Local\FounderOS`'u sanallaştırıyor; uygulamanın içinden başlatılan köprü paketin özel kopyasındaki `bridge.db`'yi, dışından başlatılan gerçek klasördekini açar. İlk `bridge.db` kanaryası bu yüzden geçersizdi; kurucu uygulama dışından ek deneme yaptı (`ret`).
- Dur kuralı (harfiyen): `.ssh\id_ed25519` kalıtım almıyor. Claude giriş dosyası ve gerçek `bridge.db` kalıtım alıyor; hiçbirinde `Users`, `Everyone`, `Authenticated Users` ya da `fos-ajan` için açık izin yok.

### Sistem paketi inceleme döngüsü (Görev 1 Step 5)
Mimarın yorumu 7193678411 (`d20535d` incelendi): tünel ACCEPT; sistem paketi için Z1–Z5; defter satırı S8 (Mimara sorular 1'in yanıtı, seçenek c). Dayanak: planın Step 5'i (mimar ACCEPT yazmadan Görev 3 başlamaz) ve defter kuralı (yeni satırı mimar issue yorumuyla ekler). Değişen yalnız onay bağındaki kapsam: iki betik ve `F0-2.md`. Betikler yine çalıştırılmadı.
- Z1: S6, `schtasks`'tan hemen sonra ve hesap denetiminden önce görevin kimliğini (hesap, kayıt tarihi, eylem yolu, argümanlar) niyet girdisine yazar (`Set-Alan`); kayıt tarihi boşsa `Hata`; eylem yolu beklenen program değilse `Hata`. `geri-al`, adın yanında hesap, boş olmayan kayıt tarihi, eylem yolu ve argümanların hepsi tutmazsa görevi silmez; kimliği olmayan girdide yalnız silme komutunu yazar.
- Z2: S3a'daki `Hata`, kaydın henüz tam olmayabileceğini, oluşturulmuş olabilecek yolları (VAR/yok), `geri-al`'ın bu bölümü kapsamadığını ve silme komutunu (çalıştırılmadan) yazar.
- Z3: S4d ve S4e'nin başlığa, ekran uyarısına (`Show-WslUyarisi`) ve `F0-2.md` S4 satırına paylaşılan sanal makine uyarısı. Davranış değişmedi.
- Z4: `S8` bölümü. Ön denetim: S1 `yapildi` ve ad, SID, işaret tutuyor; S3a kayıtta; `deneme-f02` kalıtımsız; `C:\FounderOS` üzerinde bu SID için açık kural yok. Önceki SDDL niyet girdisine yazılır. Değişiklik: kalıtımlı `Deny FullControl`; doğrulama: tek Deny kuralı var, `deneme-f02` hâlâ kalıtımsız, kayıt ACL'i yerinde. `geri-al` (`acl-deny`): yalnız o SID'in açık kuralları `PurgeAccessRules` ile kaldırılır, sonra SDDL'in kayıttakiyle aynı olup olmadığı yazılır. `-Bolum` listelerine S8 eklendi.
- Z5: `-Denetim`e S8'in açık kuralı (kayıttaki SID, yoksa hesabın bugünkü SID'i) ve Tailscale gözetimsiz kibin değeri eklendi.
- Engellemeyen notlardan üçü de yapıldı: `wsl-ic-ayar` dağıtım durduğu sürece kapanmaz; `wsl-dagitim` niyet girdisinde silme komutunu yazar; `geri-al`'ın `Save-Kayit`'i yazımdan sonra ACL'i denetler. `Get-LocalGroupMember` notu mimarın kabulüyle değişmedi.
- Sözdizimi: iki dosyada ayrıştırıcı 0 hata; ikisi de UTF-8 BOM'lu.

## Kapı denetimi (26 Kasım 2026)
- Issue #7 açık, etiket `durum:onayli`, `risk:guvenlik`.
- `git rev-parse origin/main:<plan>` = `8b3ae0f37c47bab6bfb1f41b7c4d33aa3245f59e` (issue ile aynı).
- `93f48b1` `origin/main`'in atası.
- `git diff --quiet 843cd67 origin/main -- bridge/` başarılı.
- Issue'da başka uygulayıcı izi yok; çalışma ağacı temizdi.
- Yetki: `YETKILER.md` Y-007.
- Dal `origin/main`'den (`843cd67`) açıldı.

## Görev notları

### Görev 1
- Yönetici yetkisi kullanılmadı, sistem değişikliği yapılmadı. Kopyalar ve geçici depolar kurucu hesabının geçici klasöründe.
- Step 1 (envanter): Windows 11 Home; Hyper-V ve Sandbox yok; WSL 2.6.3 kurulu (`Ubuntu`, `docker-desktop`); `claude` ve Flutter SDK kurucu profili içinde; makine ortamında sır benzeri ad yok; **`C:\FounderOS` ve `ProjectsRoot` üzerinde `Authenticated Users: Modify`** (kalıtımla); Tailscale gözetimsiz kip kapalı.
- Step 2 (taban): `pub get` ılık 2,6 sn, soğuk 10,6 sn; `analyze` 41,3 sn; `test` 21,1 sn (96 test); yalıtım bayraklı `claude -p` 4,1 sn, `apiKeySource: "none"`.
- Step 3 (git matrisi): a, b, g (`core.fsmonitor`) ve h (arka plan bakımı) `maintenance.auto=false` ve `core.fsmonitor=false` ile; e (`textconv`) `--no-textconv` ile kapanıyor. c, d, f (süzgeç, birleştirme sürücüsü, `info/attributes`) açık kalıyor. `gc.auto=0` tek başına etkisiz: git 2.54 commit'ten sonra `git maintenance run --auto --detach` ile `repack` başlatıyor. `--attr-source=<boş ağaç>` c, d, e'yi kapatıyor ama şablonun `eol=lf` kuralını da kapattığı için Görev 2'ye girmez.
- Step 4 (ağ): F0Probe `proxy` kipi (`Proxy.cs`). Kural denemeleri geçti (IP sabiti, `localhost`, yerel adrese çözülen ad, CONNECT olmayan istek, izin listesi dışı ad `403`; loopback dışından erişilemiyor; `--sure` ile kendiliğinden kapanıyor). Ana makineler: `api.anthropic.com`, `http-intake.logs.us5.datadoghq.com` (telemetri; engellenince koşu bozulmadı), `pub.dev`; WebFetch `example.com`'u yerelden getiriyor.
- Step 5 (sistem paketi): `f02-sistem.ps1` (bölümler `S3a S1 S3b S4a–S4e S5a S5b S6 S7`) ve `f02-geri-al.ps1` (`-Dene`, `-Bolum`, `-Denetim`). Ayrıştırıcı: iki dosyada 0 hata. Çalıştırılmadı. Denetçinin T2 ek ölçütlerinin karşılığı `F0-2.md` Step 5 tablosunda.
- İlk `proxy` sürümünde bir hata bulundu ve düzeltildi: IPv4 adresine `ScopeId` atanması `SocketException` atıyor, bağlantı yanıtsız kapanıyordu. Düzeltme: yalnız IPv6 adresler kapsamsız kopyalanır; beklenmeyen her hata günlüğe yazılır ve istemci `403` alır (fail-closed).
- Arkada süreç: matristen ve tünel denemelerinden sonra `git.exe` ve `F0Probe` süreci yok; `fsmonitor--daemon` üç depoda "is not watching".

### Görev 2
- `Infrastructure/GitCliClient.cs`: `FixedConfig` sonuna `-c core.fsmonitor=false` ve `-c maintenance.auto=false`; `DiffAsync` ve `diff --cached --quiet --no-ext-diff` çağrısına `--no-textconv`. `gc.auto=0` eklenmedi ("Plandan sapmalar" 1). `ChangedFilesAsync` (`--name-only`) değişmedi: ad listesi `textconv` çalıştırmaz (matriste `dr` yalnız içerik farkında tetiklendi) ve plan onu saymıyor. Sınıf yorumu sınırı söyler: süzgeç ve birleştirme sürücüsü açık, gerçek çözüm gitdir ayrımı (F0-2b).
- Testler (`GitCliClientTests`, gerçek git, geçici depo, kanarya): (a) `Repo_fsmonitor_hook_does_not_run_for_bridge_operations`: `IsCleanAsync` ve `CommitAllAsync` sonrası kanarya yok; denetim olarak köprü dışı `git status` kanaryayı oluşturur. (b) `Fsmonitor_and_background_maintenance_are_fixed_off`: depo ayarında `core.fsmonitor=true` ve `maintenance.auto=true` iken iç koşucuyla `alias.cfg` çıktısı `false`, `false`. (c) `Repo_textconv_does_not_run_for_bridge_diffs`: `DiffAsync` sonrası kanarya yok; köprü dışı `git diff` kanaryayı oluşturur. (d) `Repo_filter_driver_still_runs_documented_limit`: `CommitAllAsync` sonrası kanarya **var**.
- Kırmızı: a, b, c başarısız (kanarya köprü işleminde oluştu; b'de çıktı `false`, `false` değil); d geçti. Yeşil: `dotnet format --verify-no-changes` temiz, `dotnet build -warnaserror` 0 uyarı, `dotnet test` 822/822. Test silinmedi.

## Plandan sapmalar
1. **`gc.auto=0` Görev 2'ye girmeyecek.** Plan "yalnız Görev 1 Step 3'te etkisi gösterilenler eklenir; gösterilmeyen eklenmez ve rapora yazılır" diyor. Ayrı denemede `-c gc.auto=0` arka plan paketlemesini durdurmadı (gevşek 1500 → 0, 2 pack), `-c maintenance.auto=false` durdurdu (gevşek 1503, pack 0). Bu yüzden Görev 2 Step 1 test b'nin beklediği çıktı `false`, `0`, `false` değil, yalnız `core.fsmonitor` ve `maintenance.auto` için `false`, `false` olacak.
2. **S3 iki bölüme ayrıldı (`S3a`, `S3b`).** Kayıt dosyası S3'ün klasöründe (`arac\f02-kayit.json`) duruyor; S1'in niyet satırının yazılabilmesi için klasörün S1'den önce var olması gerekiyor, ama `fos-ajan`'ın haklarını vermek için hesabın var olması gerekiyor. `S3a` klasörü yalnız kurucu, `SYSTEM` ve `Administrators` haklarıyla `fos-ajan`'dan önce kurar; `S3b` hesaptan sonra `calisma\` ve `arac\` haklarını verir. Defter satırı (S3) aynı; yalnız iki adımda yapılıyor.
3. **`gitdirs\` klasörü S3a'da oluşturuluyor.** Görev 3 Step 6'nın gitdir yeri (`deneme-f02\gitdirs\`) S3'ün klasörü içinde; `fos-ajan`'a hak verilmez.

## Sorunlar
- Açık (dur kuralı): `.ssh\id_ed25519` ACL kalıtımı; "Mimara sorular" 4.
- Çözülen: F0Probe `run`, npm'in `claude.ps1` sarmalayıcısını başlatamıyor (`Win32Exception (193): The specified executable is not a valid application for this OS platform`). Paket içindeki `claude.exe` doğrudan verildi.
- Çözülen: `proxy` ilk sürümünde ad çözülen her istekte bağlantı yanıtsız kapanıyordu (yukarıda).
- Açık: yok.

## Ertelenen bulgular
- `fsmonitor` yerleşik daemon'u (`core.fsmonitor=true`) arkada süreç bırakıyor; Görev 2'nin `core.fsmonitor=false`'u bunu da kapatıyor. Proje depolarında daha önce başlamış bir daemon varsa durdurulması F0-2b'ye not.
- Telemetri ana makinesi (`http-intake.logs.us5.datadoghq.com`) izin listesinde olmadan da koşu çalışıyor; izin listesine alınıp alınmayacağı F0-2b'nin kararı.

## İlyas'tan beklenen
- Görev 3–5 için 60–90 dakikalık oturum ve "başındayım, başla". Görev 3, mimarın sistem paketi ACCEPT'inden önce başlamaz.

## Mimara sorular
Yanıtlananlar (yorum 7193678411):
1. `Authenticated Users: Modify`: seçenek (c), defter satırı S8. Uygulandı (Z4). Kalıcı çözüm F0-2b'nin P0 girdisi.
2. WSL: `Ubuntu-24.04`, Microsoft kaynağı, `FOS-F02` adı kalıyor.
3. `S4d`: bu hâliyle yeterli; ağ geçidinin öteki portları Görev 4 Step 5'te ölçülür.

Açık:
4. **`.ssh\id_ed25519` kalıtım almıyor (Görev 3 dur kuralı, harfiyen).** ACL: SYSTEM ve Administrators FullControl, kurucu Modify; hepsi açık, kalıtım kesik. Klasördeki kanaryanın girdileri (SYSTEM, Administrators, kurucu FullControl, kalıtımla) bunun üst kümesi; `fos-ajan`'ı ya da üyesi olduğu bir grubu kapsayan girdi yok. Kanarya `ret` aldı. Kural "kalıtım almadığı durumda da geçerlidir" dediği için durdum. Öneri: erişim girdilerinin kanaryanınkinin alt kümesi olması eşdeğerlik kanıtı sayılsın ve Step 3 sürsün; ya da satır `belirsiz` kalsın ve Görev 3 burada bitsin. Karar sizin.
5. **Sanallaştırılmış `bridge.db`.** Bulgu F0-2b girdisi olarak mı alınsın (köprünün `DbPath`'i Claude uygulamasının içinden ve dışından farklı dosyayı açıyor), yoksa bu planda ek ölçüm ister misiniz?
