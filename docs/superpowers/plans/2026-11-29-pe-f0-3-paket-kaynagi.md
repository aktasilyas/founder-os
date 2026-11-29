# P-E: F0-3 paket kaynağı dilimi (depo kapsamlı `nuget.config`, temiz geri yükleme kanıtı)

Sınıf: `risk:orta`. Yetki: `YETKILER.md` Y-017. Karar: K-034. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'sinde. Dal: `is/<no>-pe-f0-3-paket-kaynagi`. Rapor: `docs/superpowers/reports/2026-11-29-pe-f0-3-paket-kaynagi-rapor.md`.

## Beş satır (karar filtresi)

- **Sonuç:** köprünün paketleri yalnız nuget.org'dan gelir; makinedeki başka kaynak ya da çevrimdışı klasör geri yüklemeye karışamaz; boş bir paket klasöründen kilitli geri yükleme, derleme ve test geçer.
- **Neden şimdi:** P-D kilidi ve zafiyet denetimini getirdi ama kaynağı sabitlemedi (denetçi, PR #73 yorum 7258316805). Makinede Visual Studio çevrimdışı paket klasörü etkin; kilit, paketin nereden geldiğini kısıtlamaz.
- **En küçük kanıt:** `bridge/` içinde `dotnet nuget list source` tek kaynak gösterir; boş klasöre `--locked-mode` geri yükleme ve 888 test yeşil; kilit dosyaları değişmez.
- **Maliyet:** tek oturum, tahmin 20–30 dk. Kurucu yükü: yok.
- **Dur koşulu:** `nuget.config` eklenince kilit dosyalarından biri değişiyorsa ya da geri yükleme nuget.org dışında bir kaynağa, kimliğe ya da betiğe gidiyorsa düzeltme yapılmaz; çıktıyla rapora yazılır ve durulur.

## Hazır seçenekler (K-028)

Girdi: `docs/superpowers/specs/2026-11-28-pb-ci-ve-f0-3-hazir-secenekler.md`. Seçim: NuGet'in kendi yapılandırması (`packageSources` + `clear`, `packageSourceMapping`, `fallbackPackageFolders` + `clear`). Ek araç, yeni paket, ücret yok. Ayar adları ve davranışı Microsoft Learn'deki `nuget.config` başvurusundan okunur; bellekten yazılmaz. CI, sır taraması ve mobil taraf bu dilimde **yok**.

## Kapsam

Yalnız şunlar değişir:

- `bridge/nuget.config` (yeni)
- Rapor dosyası

Dokunulmaz: `bridge/AGENTS.md`, `bridge/roles/**`, `.github/**` (yönetim dosyaları), `bridge/Directory.Build.props`, `bridge/global.json`, iki `packages.lock.json` (değişirlerse dur), `bridge/src/**`, `bridge/tests/**`, `bridge/spike/**`, `mobile/**`, `src/**`. Kullanıcı ve makine düzeyindeki NuGet ayarı ile genel paket önbelleği değiştirilmez, temizlenmez.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Her görevden sonra rapor, commit, push, issue'ya tek satır. Rapora adres, kullanıcı yolu ve belirteç yazılmaz (kaynak listesinde yerel yol çıkarsa `<yerel-yol>` diye yazılır).
- Teslimde `bridge/` içinde üçü yeşil: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- Köprü çalıştırılmaz, `claude` çağrılmaz, gerçek koşu yoktur. Worktree dışına yazılmaz.
- Teslim: taslak PR. En çok bir düzeltme turu. Ölçüm: başlangıç ve bitiş saati rapora.

## Görev 1: kaynak sabitleme

- [ ] Önce: `bridge/` içinde `dotnet nuget list source` çıktısı (kaynak adları ve etkin/kapalı durumu; yollar gizlenerek) rapora.
- [ ] `bridge/nuget.config`: paket kaynakları temizlenir, tek kaynak nuget.org (`https://api.nuget.org/v3/index.json`); kaynak eşlemesi bütün paketleri (`*`) nuget.org'a bağlar; yedek paket klasörleri temizlenir. Kimlik bilgisi bölümü yok.
- [ ] Sonra: aynı komut yalnız nuget.org'u gösterir (çıktı rapora). `dotnet restore --locked-mode` geçer; `git status --porcelain` yalnız `bridge/nuget.config` gösterir.

## Görev 2: temiz geri yükleme kanıtı

- [ ] Worktree içinde boş bir klasöre (`bridge/.kanit-paketler/`; commit edilmez) geri yükleme: `dotnet restore --locked-mode --packages .kanit-paketler -warnaserror`. Ardından `dotnet build --no-restore -warnaserror` ve `dotnet test --no-build`. Üçünün son satırları ve test sayısı rapora.
- [ ] Karşı kanıt: `nuget.config` içinde kaynak eşlemesi geçici olarak var olmayan bir kaynağa çevrilir, boş klasöre geri yüklemenin düştüğü görülür (hata kodu ve son satırlar rapora), değişiklik geri alınır (`git checkout -- bridge/nuget.config` ya da commit öncesiyse elle).
- [ ] `bridge/.kanit-paketler/` silinir (yalnız bu klasör; yolu komuttan önce `git rev-parse --show-toplevel` ile doğrulanır). Olağan `dotnet restore --locked-mode` yeniden koşulur. `git status --porcelain` temiz.
- [ ] Bilinen sınır rapora aynen yazılır: kilit dosyasında yalnız `resolved` alanının bozulması `--locked-mode`'u düşürmüyor (P-D raporu); bu dilim onu kapatmaz.

## Görev 3: teslim

- [ ] Üç denetim yeşil; test sayısı önce ve sonra aynı (888).
- [ ] Rapora "mimara": `bridge/nuget.config`'in `bridge/spike/**` projelerine de uygulandığı notu; CI için önerilen üç komut (`restore --locked-mode -warnaserror`, `build --no-restore -warnaserror`, `test --no-build`).
- [ ] Taslak PR; issue'ya tek satır; dur.

## Kabul

Mimar farkı ve raporu okur; kendi kopyasında kaynak listesini, `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet test` koşar; farkın tek dosya (ve rapor) olduğunu denetler. `risk:orta`: aynı SHA için denetçi ACCEPT'i istenir. Birleştirme Y-019 şartlarıyla.
