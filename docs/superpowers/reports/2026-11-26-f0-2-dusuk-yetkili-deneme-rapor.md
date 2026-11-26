# F0-2 düşük yetkili yürütme denemesi — rapor

Plan: `docs/superpowers/plans/2026-11-26-f0-2-dusuk-yetkili-deneme.md` (r2). Issue #7. Dal: `is/7-f0-2-deneme`. Bulgular: `bridge/spike/F0-2.md`.

## Durum
Sürüyor — Görev 1 ve 2 bitti. Sistem paketi mimarın Z1–Z5 düzeltmelerinde (issue #7 yorum 7193678411); Görev 3 sistem paketi ACCEPT ve kurucuyu bekliyor.

## Kaldığı yer
- Son biten görev: Görev 2 (commit `fix(bridge): close fsmonitor, textconv and background gc paths`; SHA issue #7'deki "Görev 2 bitti" yorumunda). Görev 1: `d20535d`.
- Sıradaki iş: mimarın sistem paketi incelemesindeki Z1–Z5 (Görev 1 Step 5 döngüsü), sonra Görev 3.
- Yarım kalan iş: yok.
- Görev 3 başlamadan önce gerekenler: mimarın issue #7'de `[Mimar] sistem paketi ACCEPT` yorumu (sistem paketi ve tünel kodu), "Mimara sorular" 1'in yanıtı, kurucunun bu oturumda "başındayım, başla" demesi.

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
- Çözülen: F0Probe `run`, npm'in `claude.ps1` sarmalayıcısını başlatamıyor (`Win32Exception (193): The specified executable is not a valid application for this OS platform`). Paket içindeki `claude.exe` doğrudan verildi.
- Çözülen: `proxy` ilk sürümünde ad çözülen her istekte bağlantı yanıtsız kapanıyordu (yukarıda).
- Açık: yok.

## Ertelenen bulgular
- `fsmonitor` yerleşik daemon'u (`core.fsmonitor=true`) arkada süreç bırakıyor; Görev 2'nin `core.fsmonitor=false`'u bunu da kapatıyor. Proje depolarında daha önce başlamış bir daemon varsa durdurulması F0-2b'ye not.
- Telemetri ana makinesi (`http-intake.logs.us5.datadoghq.com`) izin listesinde olmadan da koşu çalışıyor; izin listesine alınıp alınmayacağı F0-2b'nin kararı.

## İlyas'tan beklenen
- Görev 3–5 için 60–90 dakikalık oturum ve "başındayım, başla". Görev 3, mimarın sistem paketi ACCEPT'inden önce başlamaz.

## Mimara sorular
1. **`Authenticated Users: Modify` (`C:\FounderOS`, `ProjectsRoot`).** Bugünkü ACL ile `fos-ajan` kurucunun bütün projelerine yazabilir; Görev 3 Step 2'de `ProjectsRoot` kökü ve `C:\FounderOS` kökü satırları `izin` döner ve dur kuralı tetiklenir. Değişiklik defterinde bu ACL için satır yok. Seçenekler: (a) Görev 3'ü bugünkü ACL ile koşup dur kuralının tetiklenmesini bulgu olarak almak; (b) deftere bir satır eklemek (ör. S8: `C:\FounderOS` kalıtımını kesip `Authenticated Users`'ı kaldırmak, önceki SDDL'i kayda yazmak; geri alma SDDL'i döndürür); (c) yalnız `fos-ajan` için açık `Deny` eklemek. Hangisi? Satır eklenirse sistem paketine bölümünü ben yazarım; yeni satırı yalnız siz, issue'daki bir yorumla eklersiniz.
2. Görev 4 için WSL zaten kurulu; önerinize göre yalnız ayrı dağıtımla (`FOS-F02`, `S5a`) denenecek. `S5a` Microsoft'tan `Ubuntu-24.04` indirir; dağıtım adı ya da kaynak değişsin mi?
3. `S4d`: Hyper-V kuralı ağ geçidi dışındaki trafiği engelliyor, ağ geçidinin öteki portlarını değil. Varsayılan giden eylemi `Block` yapmak (`Set-NetFirewallHyperVVMSetting`) defterde yok; ölçüm bu hâliyle yeterli mi?
