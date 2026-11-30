# DOĞRULAMA-2: APK adımı için nihai test kanıtı

**Kapsam ve yetki.** `risk:dusuk`, Y-027. Yalnız `bridge/tests/FounderOs.Bridge.Tests/Application/VerifierTests.cs` ve `docs/superpowers/reports/2026-12-01-dogrulama-2-nihai-test-kaniti-rapor.md`. Uygulayan, kurucunun başlatacağı tek Codex Cloud görevi.

**Sonuç.** TESLİM-1'deki APK adımının yalnız başarıyla biten test koşusundan sonra çağrıldığını, çok satırlı çıktı ve sayaç birleşimleriyle doğrula. Bu kanıt F0-5'in nihai özet dilimine eklenir. Üretim kodu ve doğrulayıcının son dolu satır kuralı sabit kalır.

## Kabul matrisi

Mevcut `FakeCommandRunner` ile test adımının çıkışı 0 ve öteki komutlar başarılı olacak şekilde kur.

| `flutter test` sentetik çıktısı | Beklenen rapor ve çağrı |
|---|---|
| CRLF, ilerleme satırı, geçerli `+3` nihai özet, sonda boş satırlar | `Passed`, `TestsRan=3`, APK dördüncü adım olarak bir kez çağrılır |
| Olumlu görünümlü özetin ardından ayrı bir uyarı satırı veya ilerleme satırı (iki vaka) | `Missing`, `TestsRan=null`, rapor başarısız ve son adım test, APK çağrısı yok |
| Nihai özet `+3 ~1 -2` | `Failures`, `TestsRan=3`, `Skipped=1`, `FailedTests=2`, Markdown başarısız test gerekçesini taşır, APK çağrısı yok |

Kararı yalnız adım sayısıyla ölçme. `FakeCommandRunner.Calls` sırasını ve rapor alanlarını doğrula. Var olan testleri, özellikle A55'teki açık tek-test kaydını koru. Test tabanı sayımı, özet biçimi değişikliği, gerçek Flutter ve APK koşusu bu işin kapsamı dışındadır. Mevcut davranış matrisle uyuşmazsa sapmayı raporla ve dur.

## Teslim

`bridge/` içinde `dotnet restore --locked-mode`, `dotnet build -warnaserror --no-restore`, `dotnet format --verify-no-changes --no-restore`, `dotnet test FounderOs.Bridge.sln --no-build --no-restore`. Önce `VerifierTests` odaklı koşusu, sonra tam koşu. Rapor, SHA'ları, ortamı ve geçti/başarısız/atlandı sayılarını içerir. Bir düzeltme turu. Taslak teslim PR'ı, Claude CTO'nun ayrı kopyada aynı SHA doğrulaması ve Y-027 şart 6.

[Doğrulayıcı ve mevcut son satır kuralı](https://github.com/aktasilyas/founder-os/blob/a88aa5f6ded1d416cea927c26ba83b00bae04686/bridge/src/FounderOs.Bridge/Application/Verifier.cs) · [A55 ve sınırlar](https://github.com/aktasilyas/founder-os/blob/a88aa5f6ded1d416cea927c26ba83b00bae04686/docs/superpowers/ACIK-KONULAR.md)

[Uygulama issue'su #179](https://github.com/aktasilyas/founder-os/issues/179)
