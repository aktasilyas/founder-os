# P-E: F0-3 paket kaynağı dilimi — rapor

Plan: `docs/superpowers/plans/2026-11-29-pe-f0-3-paket-kaynagi.md`. Issue: #77. Dal: `is/77-pe-f0-3-paket-kaynagi`. Uygulayan: Claude Code (Sonnet 5.5), CTO'nun başlattığı oturum (Y-011, Y-017).

## Durum

Sürüyor.

## Kaldığı yer

- Son biten: Görev 2 (temiz geri yükleme kanıtı); Görev 1 `3727e21`.
- Sıradaki: Görev 3 (teslim).
- Yarım iş: yok.

## Ölçüm

- Başlangıç: 29 Kasım 2026 19:05 (UTC+3).

## Kapılar

Plan blob `a323f8690c7d7b2cb058ea5c8b578bc5811791be` `origin/main` ile tutuyor; `674ec52` `origin/main`'in atası; `bridge/` `ebf72d2`'den beri değişmemiş (`bridge/src` ağacı `92498c7`, `bridge/tests` ağacı `7c951f2`); çalışma ağacı temizdi.

## Görev 1: kaynak sabitleme

Ayar adları Microsoft Learn'den okundu (`nuget-config-file`, `auditing-packages`). Belgede `<clear />` `packageSources`, `auditSources` ve (örnek dosyada) `packageSourceMapping` için gösteriliyor; `disabledPackageSources` ve `fallbackPackageFolders` için açık örnek yok. Etkin sonuç aşağıdaki `config get all` çıktısıyla doğrulandı.

**Önce** (`bridge/` içinde `dotnet nuget list source`):

```
1.  nuget.org [Etkin]
    https://api.nuget.org/v3/index.json
2.  Microsoft Visual Studio Offline Packages [Etkin]
    <yerel-yol>
```

**`bridge/nuget.config`:** `packageSources`, `auditSources` tek kaynak nuget.org; `packageSourceMapping` `*` → nuget.org; `disabledPackageSources` ve `fallbackPackageFolders` yalnız `<clear />`. Kimlik bilgisi bölümü yok.

**Sonra** (olağan ayar hiyerarşisi, `--configfile` yok):

```
dotnet nuget list source
1.  nuget.org [Etkin]
    https://api.nuget.org/v3/index.json
```

`dotnet nuget config get all` SDK 10.0.404'te var. Çıktı (parola, belirteç, anahtar satırı süzgeçten geçirildi; çıktıda böyle satır yoktu):

```
packageSources:
	clear
	add key="nuget.org" value="https://api.nuget.org/v3/index.json"

fallbackPackageFolders:
	clear

auditSources:
	clear
	add key="nuget.org" value="https://api.nuget.org/v3/index.json"

packageSourceMapping:
	clear
	packageSource key="nuget.org"

disabledPackageSources:
	clear
```

Paket ve denetim kaynağı yalnız nuget.org.

`dotnet restore --locked-mode`: çıkış 0, iki proje geri yüklendi. `git status --porcelain`: yalnız `?? bridge/nuget.config`.

## Görev 2: temiz geri yükleme kanıtı

Geçici klasör kuralı: her dizin oluşturulmadan önce `git rev-parse --show-toplevel` worktree kökünü verdi; dizin önceden yoktu, uygulayan `mkdir` ile oluşturdu, boştu; `LinkType` boş (bağ ya da junction değil). Silmeden hemen önce kök ve bağ denetimi yinelendi (`LinkType` boş, `ReparsePoint` özniteliği yok) ve yalnız o dizin silindi. Genel önbellek ve kullanıcı ayarına dokunulmadı.

**Olumlu kanıt** (`bridge/.kanit-olumlu/`):

```
dotnet restore --locked-mode --no-http-cache --force --packages .kanit-olumlu -warnaserror
  Geri yüklenecek projeler belirleniyor...
  ...\src\FounderOs.Bridge\FounderOs.Bridge.csproj geri yüklendi (7,44 sn içinde).
  ...\tests\FounderOs.Bridge.Tests\FounderOs.Bridge.Tests.csproj geri yüklendi (7,53 sn içinde).
(çıkış 0)
```

İki projenin `obj/project.assets.json` dosyasında: `packageFolders` tek giriş `<worktree>\bridge\.kanit-olumlu`; `restore.packagesPath` aynı dizin; `restore.fallbackFolders` yok; `restore.sources` yalnız `https://api.nuget.org/v3/index.json`.

Aynı geri yükleme çıktısıyla:

```
dotnet build --no-restore -warnaserror
Oluşturma başarılı oldu.
    0 Uyarı
    0 Hata
(çıkış 0)

dotnet test --no-build
Başarılı!  - Başarısız:     0, Başarılı:   888, Atlanan:     0, Toplam:   888 - FounderOs.Bridge.Tests.dll (net10.0)
(çıkış 0)
```

**Olumsuz kanıt** (`bridge/.kanit-olumsuz/`, ayrı ve boş): `nuget.config` içinde `<packageSource key="nuget.org">` geçici olarak `<packageSource key="tanimsiz-kaynak">` yapıldı (paket kaynaklarında böyle bir ad yok). Aynı bayraklarla:

```
dotnet restore --locked-mode --no-http-cache --force --packages .kanit-olumsuz -warnaserror
error NU1100: 'net10.0' için 'Microsoft.Data.Sqlite (>= 10.0.15)' çözümlenemiyor. PackageSourceMapping etkinleştirildi, şu kaynak(lar) değerlendirilmedi: nuget.org.
  (aynı NU1100: Microsoft.AspNetCore.Mvc.Testing, Microsoft.NET.Test.Sdk, xunit, xunit.runner.visualstudio)
  ...\src\FounderOs.Bridge\FounderOs.Bridge.csproj geri yüklenemedi (139 ms içinde).
  ...\tests\FounderOs.Bridge.Tests\FounderOs.Bridge.Tests.csproj geri yüklenemedi (146 ms içinde).
(çıkış 1)
```

Hata kodu NU1100; metin başarısızlığın kaynak eşlemesinden geldiğini söylüyor ("PackageSourceMapping etkinleştirildi, şu kaynak(lar) değerlendirilmedi: nuget.org"). Ağ hatası (zaman aşımı, DNS, TLS) yok. Değişiklik `git checkout -- bridge/nuget.config` ile geri alındı.

**Temizlik:** iki geçici dizin silindi. Olağan `dotnet restore --locked-mode` çıkış 0. `git status --porcelain` boş; iki `packages.lock.json` için `git diff --stat` boş.

**Bilinen sınır (aynen):** kilit dosyasında yalnız `resolved` alanının bozulması `--locked-mode`'u düşürmüyor (P-D raporu); bu dilim onu kapatmaz.

## Plandan sapmalar

- Olumlu geri yüklemenin tam çıktısı ilk koşuda yanlışlıkla worktree'nin bir üst klasörüne (`.claude/worktrees/`) günlük dosyası olarak yazıldı; fark edilince oturumun geçici klasörüne taşındı, worktree dışında iz kalmadı. İçerik yalnız geri yükleme çıktısıydı. Sonraki çıktılar oturumun geçici klasörüne yazıldı.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
