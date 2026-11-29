# P-D: F0-3 çalışma zamanı dilimi (köprü `net10.0`, kilit dosyası, zafiyet denetimi)

Sınıf: `risk:orta`. Yetki: `YETKILER.md` Y-017. Karar: K-034. Uygulayan: Claude Code (Opus 5.5), tek oturum, kendi worktree'sinde. Dal: `is/<no>-pd-f0-3-calisma-zamani`. Rapor: `docs/superpowers/reports/2026-11-29-pd-f0-3-calisma-zamani-rapor.md`.

## Beş satır (karar filtresi)

- **Sonuç:** köprü desteklenen bir çalışma zamanında derlenir ve test edilir; bağımlılıklar kilitlidir; bilinen zafiyetli paket derlemeyi düşürür. F0-3'ün köprü tarafı kapanır.
- **Neden şimdi:** .NET 8 ve .NET 9 desteği 10 Kasım 2026'da bitti; .NET 10 (LTS) 14 Kasım 2028'e dek destekli (Microsoft destek sayfası, 29 Kasım 2026 okuması). Köprü bugün desteklenmeyen `net8.0`'da.
- **En küçük kanıt:** `net10.0`'da 881+ test yeşil; kilit dosyası depoda; `--locked-mode` geri yükleme geçiyor.
- **Maliyet:** tek oturum, tahmin 45–60 dk. Kurucu yükü: bir kurulum komutu (aşağıdaki ön koşul).
- **Dur koşulu:** `net10.0`'a geçiş test dosyaları ve proje dosyaları dışında kod değişikliği gerektiriyorsa (kırılan API, davranış farkı) düzeltme yapılmaz; hata metniyle rapora yazılır ve durulur.

## Hazır seçenekler (K-028)

Girdi: `docs/superpowers/specs/2026-11-28-pb-ci-ve-f0-3-hazir-secenekler.md`. Seçim: kilit için SDK'nın kendi özelliği (`RestorePackagesWithLockFile`), zafiyet için SDK'daki NuGetAudit. Ek araç, yeni paket, ücret yok. Sır taraması (gitleaks), mobil taraf (osv-scanner) ve CI bu dilimde **yok**; ayrı plan ve ayrı karar.

## Ön koşul (kritik kapı; kurucu)

Makinede yalnız SDK 9.0.308 var. .NET 10 SDK kurulumu yönetici ister ve Y-018 dışındadır: kurucu çalıştırır (`winget install --id Microsoft.DotNet.SDK.10 --exact --source winget`; 29 Kasım yoklamasında sürüm 10.0.404, yayımcı Microsoft). Uygulayan başlarken `dotnet --list-sdks` çıktısında 10.0.x görmüyorsa hiçbir dosyayı değiştirmez, issue'ya yazar ve durur. SDK'yı uygulayan kurmaz.

Sıra: bu iş P-C birleştikten sonra başlar (ikisi de test projesine dokunur).

## Kapsam

Yalnız şunlar değişir:

- `bridge/global.json` (yeni)
- `bridge/src/FounderOs.Bridge/FounderOs.Bridge.csproj`, `bridge/tests/FounderOs.Bridge.Tests/FounderOs.Bridge.Tests.csproj`
- `bridge/src/FounderOs.Bridge/packages.lock.json`, `bridge/tests/FounderOs.Bridge.Tests/packages.lock.json` (yeni)
- `bridge/Directory.Build.props` (yeni; yalnız kilit ve denetim ayarı)
- Yalnız `net10.0` derleyicisinin yeni uyarısı yüzünden kırılan satırlar (`-warnaserror`): en dar düzeltme, dosya ve uyarı kodu rapora yazılır. Davranış değişmez.
- Rapor dosyası

Dokunulmaz: `bridge/AGENTS.md` ve `bridge/roles/**` (yönetim dosyaları), `bridge/spike/**` (çözüm dosyasında değil; `net8.0` kalır, rapora not), `mobile/**`, `src/**`, `docs/**` (rapor dışında). Kalite kapısı, yürütme, kimlik ve izolasyon kodunun davranışı değişmez.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Her görevden sonra rapor, commit, push, issue'ya tek satır. Rapora adres, kullanıcı yolu ve belirteç yazılmaz.
- Her görev `bridge/` içinde üçü yeşilken biter: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- Köprü çalıştırılmaz, `claude` çağrılmaz, gerçek koşu yoktur.
- Paket yalnız nuget.org'dan, yalnız mevcut paketlerin sürümü yükseltilerek gelir; yeni paket adı eklenmez. Beklenmeyen kaynak, kimlik isteği ya da geri yükleme betiği görülürse dur.
- Teslim: taslak PR. En çok bir düzeltme turu. Ölçüm: başlangıç ve bitiş saati rapora.

## Görev 1: SDK sabitleme ve hedef çerçeve

- [ ] Önce: `dotnet test` sonucu (test sayısı) rapora.
- [ ] `bridge/global.json`: kurulu 10.0.x SDK sürümü, `rollForward: latestPatch`.
- [ ] İki proje dosyasında `TargetFramework` `net10.0`.
- [ ] `Microsoft.Data.Sqlite` ve `Microsoft.AspNetCore.Mvc.Testing` 10.0.x'in son yamasına. `Microsoft.NET.Test.Sdk`, `xunit`, `xunit.runner.visualstudio` yalnız `net10.0`'da çalışmıyorsa yükseltilir; xunit ana sürümü (2.x) değişmez.
- [ ] Üç denetim yeşil. Test sayısı öncekiyle aynı.

## Görev 2: kilit dosyası

- [ ] `bridge/Directory.Build.props`: `RestorePackagesWithLockFile=true`.
- [ ] `dotnet restore` ile iki `packages.lock.json` üretilir ve commit edilir.
- [ ] `dotnet restore --locked-mode` geçer. Karşı kanıt: kilit dosyasında bir sürüm elle bozulur, `--locked-mode` düşer (çıktının son satırları rapora), dosya geri alınır (`git checkout --`).

## Görev 3: zafiyet denetimi

- [ ] `Directory.Build.props`: `NuGetAudit=true`, `NuGetAuditMode=all`, `NuGetAuditLevel=low`. NU1900 (denetim verisi alınamadı) ve NU1901–NU1904 `-warnaserror` ile derlemeyi düşürür; bastırma (`NoWarn`) eklenmez.
- [ ] Bugünkü bağımlılıklarla derleme temiz. Zafiyet uyarısı çıkarsa paket yükseltilerek kapatılır; kapatılamıyorsa dur.
- [ ] Karşı kanıt: geçici olarak bilinen zafiyetli eski bir paket sürümüne inilir (ör. `Microsoft.Data.Sqlite`'ın zafiyet kaydı olan bir sürümü; yoksa bu madde "kurulamadı" diye rapora girer), derlemenin NU190x ile düştüğü görülür, değişiklik geri alınır.

## Görev 4: teslim

- [ ] Üç denetim ve `dotnet restore --locked-mode` yeşil; test sayısı önce ve sonra; `dotnet --info`'dan yalnız SDK ve çalışma zamanı sürümü rapora.
- [ ] Rapora "mimara": `bridge/AGENTS.md` komut tablosuna `dotnet restore --locked-mode` eklenmesi önerisi (yönetim dosyası; bu iş değiştirmez).
- [ ] Taslak PR; issue'ya tek satır; dur.

## Kabul

Mimar farkı ve raporu okur; kendi kopyasında `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet test` koşar; farkın kapsam içinde kaldığını ve davranış değiştiren kod olmadığını denetler. `risk:orta`: aynı SHA için denetçi ACCEPT'i istenir. Birleştirme Y-019 şartlarıyla.
