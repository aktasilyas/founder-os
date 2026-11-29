# P-D F0-3 çalışma zamanı dilimi — rapor

Plan: `docs/superpowers/plans/2026-11-29-pd-f0-3-calisma-zamani.md` · Issue: #72 · Dal: `is/72-pd-f0-3-calisma-zamani` · Uygulayan: Claude Code (Opus 5.5), CTO'nun başlattığı oturum (Y-011, Y-017).

## Durum

Sürüyor.

## Kaldığı yer

Son biten: Görev 2. Sıradaki: Görev 3 (zafiyet denetimi). Yarım iş yok.

## Ölçüm

- Başlangıç: 29 Kasım 2026, 18:17 (yerel saat).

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

Yok.
