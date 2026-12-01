# SAĞLAYICI-2: kapanış kaydında sonuç işaretinin doğrulanması

**Sınıf ve sahip.** `risk:orta`, Y-027. Kurucunun başlatacağı tek Codex Cloud görevi. [Issue #184](https://github.com/aktasilyas/founder-os/issues/184). Başlangıç için [#176](https://github.com/aktasilyas/founder-os/issues/176) birleşmiş ve önceki yazan durmuş olmalı.

**Amaç.** Sağlayıcının kapanış kaydında başarı açık ve doğru türde bildirilmeli. Var olan ayrıştırıcı `is_error` yalnız boolean `true` olduğunda hata saptıyor. Var olan sonuç akışı ve iş hatası yolu bu değişikliği taşır. Aynı zamanda çalışan sağlayıcı eklenmez. [Denetçi gözlemi](https://github.com/aktasilyas/founder-os/pull/177#issuecomment-7303067978)

## Sözleşme

- `result` kaydındaki `is_error` alanı boolean ise mevcut başarı/hata eşlemesini, metin fallback'ini, oturum bilgisini ve telemetriyi koru. Sonuç metni veya kullanım alanlarını zorunlu kılma.
- Alan eksik ya da boolean dışında ise kapanışı sabit, redakte bir hataya çevir. Bu dalda metin ve sayaçları geçerli sonuç olarak taşıma. Var olan `JobWorker` hata yolunu kullan. Geçersiz kapanışı sessizce atlama. Diğer satır türlerinin ayrıştırma ve kapanış sırasını koru.
- Mevcut sentetik sağlayıcı örneklerini ve çağrı noktalarını önce oku. Başarılı olarak desteklenen bir örnek boolean taşımıyorsa varsayımla sözleşme değiştirme, çelişkiyi raporla ve dur.

## Yazma kapsamı

- `bridge/src/FounderOs.Bridge/Application/StreamJsonParser.cs`
- `bridge/tests/FounderOs.Bridge.Tests/Application/StreamJsonParserTests.cs` ve `bridge/tests/FounderOs.Bridge.Tests/Application/JobWorkerTests.cs`
- `docs/superpowers/reports/2026-12-01-saglayici-2-sonuc-isareti-rapor.md`

## Kanıt ve teslim

1. Ayrıştırıcıda geçerli başarı ve hata regresyonlarını koru. Eksik ve yanlış türde sonuç işaretinde istisnasız, sabit hata doğrula. Yalnız kullanım sayacını sınayan yerel fikstürler geçerli kapanış işaretiyle kurulabilir. Beklentileri, kayıtlı sağlayıcı örneklerini ve başarı testlerini koru.
2. Mevcut sahte koşucuyla, geçersiz kapanış sonunda süreç çıkışı sıfır olsa da işin `Failed` kaldığını, sonuç gövdesi, onay kapısı ve sonraki aşama çıkmadığını doğrula. #176 matrisini koru. Köprü süreci, canlı sağlayıcı, yeni bağlantı ve gerçek veri kapsam dışıdır.
3. `bridge/` altında `dotnet restore --locked-mode`, `dotnet build -warnaserror --no-restore`, `dotnet format --verify-no-changes --no-restore`, `dotnet test FounderOs.Bridge.sln --no-build --no-restore`. Odaklı kırmızı/yeşil ve tam koşuyu SHA, ortam ve test sayılarıyla raporla. Tek düzeltme turu. Taslak teslim PR'ı, Claude CTO'nun ayrı kopyası ve aynı SHA'da bağımsız denetçi ACCEPT'i Y-027 şart 6'ya göre.

Gözetimli sentetik provaya sonuç verisi kanıtı sağlar. F0-2b/A54 ve bağlayıcı P0 kabul kapıları açık kalır.
