# F0-5a · Doğrulama tabanı ve SHA kanıt matrisi (#208)

**Sınıf ve yetki** — `risk:orta`, Y-027. F0-5 açık kabul koşullarına dayandığı için plan ve teslim aynı SHA’da denetçi incelemesinden geçer. Sınıf içi sentetik ölçüm. Yalnız rapor yazılır.

**Tek yazma yolu** — `docs/superpowers/reports/2026-12-01-f0-5a-dogrulama-taban-sahitligi-rapor.md`.

1. Geçerli onay bağındaki tabanda mevcut `VerifierTests`’i çalıştır. Raporda SDK/ortam, komut, tam test SHA’sı ve geçti/başarısız/atlandı sayısı olsun. Sıfır test, tek test, nihai özet eksik, skip ve APK adımı vakalarını mevcut test adlarıyla eşleştir. `F0_5_bugun_single_test_passes` A55’in açık ölçümü olarak yazılır.
2. Test adını, girdiyi, sonucu ve kanıt türünü listele. `FakeCommandRunner` üzerinden ölçülen davranışı sentetik olarak kaydet. Yapılandırılmış Flutter çıktısı, taban test sayısı ve gerçek APK için eksik kanıtı ayrı satıra yaz.
3. A56 için rapor örnekleri: test edilen SHA = incelenen SHA = aday uç; test edilen ya da incelenen SHA farklı; bir SHA eksik. Son iki durumda aday uç için doğrulama kanıtı yoktur. Mevcut birleştirme davranışı üzerine çıkarım yapma. Kod veya mevcut test değiştirilmez; gerçek kapı bağlantısı ve F0-5/P0 kabulü ayrı işte kalır.

**Denetimler** — `bridge/` içinde `dotnet restore --locked-mode -warnaserror`, `dotnet format --verify-no-changes --no-restore`, `dotnet build --no-restore -warnaserror`, `dotnet test --no-build --no-restore --filter FullyQualifiedName~VerifierTests`. Gerçek Flutter/APK ya da çalışan köprü kullanılmaz.

[Issue #208](https://github.com/aktasilyas/founder-os/issues/208) · [A55 ve A56](https://github.com/aktasilyas/founder-os/blob/1e4c35cacad5d79386f7aa4e31357814db59d796/docs/superpowers/ACIK-KONULAR.md#L32-L33)
