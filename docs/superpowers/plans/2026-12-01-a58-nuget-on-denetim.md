# A58-1 · .NET kilitli geri yükleme ön denetimi (#209)

**Sınıf ve yetki** — `risk:dusuk`, Y-027. Y-030 rutin adayı. Claude CTO aynı blob için bağımsız plan kabulü ve rutin sınıfı teyidi verir. Uygulama, plan bağımsız birleştikten ve tek yazan doğrulandıktan sonra başlar.

**Sonuç** — O7’de tekrarlayan olay, salt okunur NuGet HTTP önbelleği ile eski `project.assets.json` tanısının birleşiminden kaynaklandı. .NET doğrulaması için bağımsız, yeniden çalıştırılabilir bir Bash ön denetimi kullan. AKIŞ-1, DOĞRULAMA-2 ve #197 raporlarındaki çözümü tek komutta tut.

**Yazma kapsamı**

- `bridge/tests/restore-preflight.sh`
- `bridge/README.md`
- `docs/superpowers/reports/2026-12-01-a58-nuget-on-denetim-rapor.md`

1. Skript kendi konumundan `FounderOs.Bridge.sln` dosyasını bulur. Her çağrı kendine ait geçici bir dizin oluşturur ve yazılabilirliğini bir dosya oluşturarak denetler. Dizin hazırlanamazsa restore çalışmaz. `NUGET_HTTP_CACHE_PATH` yalnız restore alt sürecine verilir. Dizinin temizliği yalnız bu çağrının oluşturduğu yolla sınırlı kalır.
2. `dotnet restore --locked-mode --force-evaluate -warnaserror` çalışır ve çıkış kodu ile tanı korunur. Ağ/audit hatasında bir sonraki derleme adımına geçilmez. README’ye Bash çağrısını ve Windows için aynı kilitli restore bayraklarıyla mevcut .NET denetim adımlarını yaz.
3. Ayrı sentetik kopyada NuGet’in salt okunur devralınan HTTP önbelleği ve eski `NU1900/NU1905` içeren restore çıktısını kullan. Beklenen sonuç, devralınan dizine yazmadan her iki `project.assets.json` dosyasının yeniden değerlendirilmesi ve eski tanıların temizlenmesi. Yazılamayan geçici kökü ve restore/audit hatasını birer kontrollü negatif vaka olarak doğrula. Fixture ya da geçici dosyalar depoya girmez.

**Denetimler** — `bash -n bridge/tests/restore-preflight.sh`; kök dizinden `bash bridge/tests/restore-preflight.sh`. `bridge/` içinde `dotnet format --verify-no-changes --no-restore`, `dotnet build --no-restore -warnaserror`, `dotnet test --no-build --no-restore`. Raporda ortam, test SHA’sı ve önce/sonra tanısı ile sayıları kaydet. Claude CTO aynı teslim SHA’sında Windows .NET denetimini yapar.

**Sınır** — Paketler, kilit dosyaları ve NuGet audit ayarları korunur. CI, yönetim yolları, F0-3 kabulü ve çalışan köprü kapsam dışıdır.

[Issue #209](https://github.com/aktasilyas/founder-os/issues/209) · [#197’nin NuGet kaydı](https://github.com/aktasilyas/founder-os/blob/628d3c74fadf2c26123ba0e007053bbec389b73e/docs/superpowers/reports/2026-12-01-durdurma-1-is-iptali-yalitimi-rapor.md#L32)
