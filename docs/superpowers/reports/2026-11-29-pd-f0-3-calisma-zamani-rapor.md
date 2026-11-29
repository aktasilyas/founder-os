# P-D F0-3 çalışma zamanı dilimi — rapor

Plan: `docs/superpowers/plans/2026-11-29-pd-f0-3-calisma-zamani.md` · Issue: #72 · Dal: `is/72-pd-f0-3-calisma-zamani` · Uygulayan: Claude Code (Opus 5.5), CTO'nun başlattığı oturum (Y-011, Y-017).

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi ve `risk:orta` gereği aynı SHA için denetçi ACCEPT'i).

## Kaldığı yer

Son biten: Görev 4 (teslim). Taslak PR #73. Sıradaki: mimar incelemesi. Yarım iş yok.

## Ölçüm

- Başlangıç: 29 Kasım 2026, 18:17; bitiş: 18:35 (yerel saat). Düzeltme turu yok.
- SDK 10.0.404; çalışma zamanı Microsoft.NETCore.App 10.0.15, Microsoft.AspNetCore.App 10.0.15.
- Test sayısı: önce 888/888 (`net8.0`), sonra 888/888 (`net10.0`).

## Görev 1: SDK sabitleme ve hedef çerçeve

- Önce (`net8.0`, SDK 10.0.404 ile): 888/888 başarılı.
- `bridge/global.json`: `10.0.404`, `rollForward: latestPatch`.
- İki proje `net10.0`.
- `Microsoft.Data.Sqlite` 8.0.11 → 10.0.15, `Microsoft.AspNetCore.Mvc.Testing` 8.0.11 → 10.0.15 (nuget.org'daki son 10.0.x yaması, 29 Kasım okuması). Kurulu çalışma zamanı da 10.0.15.
- `Microsoft.NET.Test.Sdk` 17.8.0, `xunit` 2.5.3, `xunit.runner.visualstudio` 2.5.3 değişmedi: `net10.0`'da çalışıyorlar.
- Denetimler: `dotnet format --verify-no-changes` yeşil; `dotnet build -warnaserror` 0 uyarı, 0 hata; `dotnet test` 888/888. Yeni derleyici uyarısı çıkmadı; kod satırı değişmedi.

## Görev 2: kilit dosyası

- `bridge/Directory.Build.props`: yalnız `RestorePackagesWithLockFile=true`.
- `dotnet restore` iki `packages.lock.json` üretti (kaynak 6 girdi, test 54 girdi; tümü nuget.org paketleri, içerik karmalı).
- `dotnet restore --locked-mode --force`: geçti (çıkış 0).
- Karşı kanıtlar (her biri geçici; sonra `git checkout --` ile geri alındı, `git status` yalnız bu görevin üç yeni dosyasını gösterdi):
  - A. Kilitte doğrudan paketin `requested` aralığı `[10.0.15, )` → `[10.0.14, )`: çıkış 1, `error NU1004: Microsoft.Data.Sqlite paket başvurusunun [10.0.14, ) olan sürümü [10.0.15, ) olarak değiştirildi. Paketler kilit dosyası proje bağımlılıkları ile tutarlı olmadığından geri yükleme kilitli modda çalıştırılamıyor.`
  - B. Proje dosyasında sürüm 10.0.15 → 10.0.14, kilit güncellenmeden (gerçek sapma durumu): çıkış 1, aynı NU1004 (iki satır: proje başvurusu ve paket sürümü).
  - C. Kilitte `Microsoft.Data.Sqlite` `contentHash` bozuldu: çıkış 1, `error NU1403: Paket içerik karması Microsoft.Data.Sqlite.10.0.15 için doğrulanamadı. Paket, son geri yüklemeden farklı.`
  - D. İlk deneme, kilitte yalnız `resolved` 10.0.15 → 10.0.14: `--locked-mode --force` **hata vermedi** (çıkış 0), ama `obj/project.assets.json` boş paket grafiğiyle yazıldı (`"libraries": {}`). Yani bu tür bozulma geri yüklemede değil, sonraki derlemede (eksik paket) yakalanır. Bulgu olarak aşağıda.
- Denetimler: format yeşil; `build -warnaserror` 0 uyarı, 0 hata; test 888/888.

## Görev 3: zafiyet denetimi

- `Directory.Build.props`: `NuGetAudit=true`, `NuGetAuditMode=all`, `NuGetAuditLevel=low`. `NoWarn` yok. Denetim verisi nuget.org'dan geliyor (ayrıntılı günlükte `api.nuget.org/v3/vulnerabilities/index.json` ve 29 Kasım güncelleme dosyası).
- Bugünkü bağımlılıklarla: `restore --locked-mode` NU19xx yok; `build -warnaserror --no-incremental` 0 uyarı, 0 hata. Kapatılacak zafiyet çıkmadı.
- Aday arama: nuget.org kayıt verisinde beş doğrudan paketin (`Microsoft.Data.Sqlite`, `Microsoft.AspNetCore.Mvc.Testing`, `Microsoft.NET.Test.Sdk`, `xunit`, `xunit.runner.visualstudio`) hiçbir sürümünde doğrudan kayıt yok. Geçişli: `SQLitePCLRaw.lib.e_sqlite3` 2.0.x sürümlerinde GHSA-2m69-gcr7-jv3q (yüksek). `Microsoft.Data.Sqlite` 6.0.0 bunu (2.0.6) çeker; yeni paket adı eklenmeden kullanıldı.
- Karşı kanıt (geçici; yalnız `src/FounderOs.Bridge` için `restore`; derleme, test ve çalıştırma yok). Proje dosyasında `Microsoft.Data.Sqlite` 10.0.15 → 6.0.0:
  1. Kilit uyuşmazlığı, ayrı: `restore --locked-mode --force` → çıkış 1, `error NU1004: Microsoft.Data.Sqlite paket başvurusunun …` (denetimden önce kilit düşürüyor).
  2. Denetim hatası, ayrı: `restore --force -warnaserror` (kilitsiz kip) → çıkış 1, `error NU1903: 'SQLitePCLRaw.lib.e_sqlite3' 2.0.6 paketinde önem derecesi yüksek olan bilinen bir https://github.com/advisories/GHSA-2m69-gcr7-jv3q güvenlik açığı var`.
  3. Aynı geri yükleme `-warnaserror` olmadan → çıkış 0, aynı satır `warning NU1903` olarak. `dotnet build -warnaserror` geri yükleme uyarılarını hataya çevirdiği için derleme bu noktada düşer; zafiyetli sürümle derleme denenmedi (denetçinin bağlayıcı notu).
  - Geri alma: `git checkout --` proje dosyası ve kilit; ardından `restore --locked-mode --force` ile `obj/` yeniden doğru sürüme döndü. `git status`: yalnız `Directory.Build.props` (bu görevin değişikliği). Not: 6.0.0 ve SQLitePCLRaw 2.0.6 paketleri makinenin NuGet önbelleğine indi; hiçbir derlemeye girmedi.
- NU1900 (denetim verisi alınamadı): ağ kesilmeden üretilemez; **ölçülmedi**. NU1901 (düşük), NU1902 (orta), NU1904 (kritik): eldeki adayla yalnız NU1903 görüldü; ötekiler **ölçülmedi**. Hepsi aynı `-warnaserror` yolundan geçer, bastırma yok.
- Denetimler (geri almadan sonra): restore locked yeşil, format yeşil, build 0 uyarı, test 888/888.

## Görev 4: teslim

- Son durum (`9a02c84`, `bridge/` içinde): `dotnet restore --locked-mode --force` yeşil, `dotnet format --verify-no-changes` yeşil, `dotnet build -warnaserror` 0 uyarı 0 hata, `dotnet test` 888/888.
- Fark yalnız planın kapsamındaki yedi dosya: `bridge/global.json`, `bridge/Directory.Build.props`, iki proje dosyası, iki `packages.lock.json`, bu rapor. C# kod satırı değişmedi; yeni paket adı yok.

## Plandan sapmalar

Yok.

## Sorunlar

Yok.

## Ertelenen bulgular

- Makinenin NuGet kaynak listesinde nuget.org'un yanında Visual Studio'nun yerel çevrimdışı paket klasörü ("Microsoft Visual Studio Offline Packages") etkin. Makine düzeyinde ayar; bu iş değiştirmedi. Klasörde köprünün kullandığı paketlerin hiçbiri yok (yalnız eski `Microsoft.NETCore.*`, `Microsoft.CSharp` vb.). Kaynağı tek nuget.org'a sabitlemek (`bridge/nuget.config`, `<clear />`) kapsam dışı; mimara öneri.
- `bridge/spike/**` çözüm dosyasında değil; `net8.0` kaldı (plan gereği dokunulmadı). Not: `spike/F0Probe` ve `spike/Runner` projeleri `bridge/` altında olduğu için `bridge/global.json` ve `bridge/Directory.Build.props` onlara da uygulanır: biri `spike/` içinde geri yükleme yaparsa SDK 10.0.404 kullanılır ve yeni bir `packages.lock.json` oluşur. Bu işte spike derlenmedi.
- Kilitte yalnız `resolved` alanının elle değiştirilmesi `--locked-mode`'u düşürmüyor (Görev 2, D). Kilit bütünlüğünün asıl kapısı derlemenin kendisi ve NU1004/NU1403; CI kurulurken `restore --locked-mode` ile birlikte `build --no-restore` koşulması önerilir.

## İlyas'tan beklenen

Yok.

## Mimara sorular

- Öneri: `bridge/AGENTS.md` komut tablosuna `dotnet restore --locked-mode` satırı (yönetim dosyası; bu iş değiştirmedi).
- Öneri: kaynağı tek nuget.org'a sabitleyen `bridge/nuget.config` (`<clear />`) ayrı küçük iş olarak (Ertelenen bulgular).
