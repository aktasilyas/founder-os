# MA-1: doğrulamada takılan işi telefondan kurtarma, köprü tarafı

Sınıf: `risk:orta` (iş akışı kuralı değişir). Yetki: `YETKILER.md` Y-017. Karar: K-044 sıra 1 (ana akışın uçtan uca eksikleri). Uygulayan: Claude Code (Opus 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-ma-1-dogrulama-kurtarma`. Rapor: `docs/superpowers/reports/2026-11-30-ma-1-dogrulama-kurtarma-kopru-rapor.md`. MA-2 (telefon) aynı anda yürüyebilir; aşağıdaki sözleşmeye göre yazılır.

## Beş satır

- **Sonuç:** Doğrulaması iki kez düşen iş telefondan geri kazanılır. "Yeniden dene", aynı kodda doğrulamayı yinelemek yerine geliştiriciye düzeltme turu açar. İstenirse kurucunun kısa notu da eklenir.
- **Neden:** Bugün doğrulama bir kez kendiliğinden düzeltilir (`VerifyFix`). İkinci düşüşte `Pipeline.Next` null döner. `RetryOf` aynı aşamayı aynı kodla yeniden koşar ve iş yine düşer. Madde bırakılamaz, düzeltme isteği de birleşmiş madde ister. Proje telefondan kurtarılamaz (`Pipeline.cs:36-39`, `PipelineService.cs:71-78`, `FixBudget.cs:36`).
- **En küçük kanıt:** Birim ve uç testleri yeşil. Senaryo: Verify düşer, VerifyFix koşar, Verify yine düşer, retry yapılır. Sonuç: `Develop`/`UserFix` işi açılır, maddenin dalında, notla. Ardından gelen Verify yeniden bir kez kendiliğinden düzeltilebilir.
- **Maliyet:** tek oturum, tahmin 45–60 dk. Kurucu yükü: yok.
- **Dur:** Değişiklik şema, `JobReason` enum'u ya da telefonun okuduğu bir alanda kırıcı değişiklik gerektirirse dur ve rapora yaz.

## Sözleşme (MA-2 ile ortak)

- `POST /api/jobs/{id}/retry` isteğe bağlı JSON gövde alır: `{ "note": "<metin>" }`. Gövde yoksa ya da boşsa bugünkü davranış sürer. `note` kırpılır, boşsa yok sayılır, en çok 2000 karakter olur; fazlası 400 ve `ErrorResponse`.
- Düşen iş `Verify` ise, `FeatureSeq`'i varsa ve `Quality.Fixable == true` ise yeni iş şöyle açılır: `Stage = Develop`, `Reason = UserFix`, `Branch` = düşen işin dalı, `Note` = kurucunun notu. Not yoksa sabit metin: "Doğrulama iki kez düştü; doğrulama raporundaki hataları düzelt." Yanıt bugünkü gibi `201` ve yeni iş. Telefon yeni işin `stage` alanından geliştiriciye gittiğini anlar.
- Öteki düşen işlerde `note` yok sayılır, davranış değişmez.
- Proje klasörü yoksa ya da git deposu değilse retry `409` döner, yeni ileti `ApiMessages.MissingRepo`: "Proje klasörü bulunamadı ya da git deposu değil; bilgisayardan bakılmalı." Bugün bu durumda iş açılıyor ve işçi onu hemen düşürüyordu.

## Kapsam

Değişir: `Application/PipelineService.cs` (`RetryOf`), `Api/JobEndpoints.cs` (retry gövdesi, `MissingRepo` denetimi), `Api/Contracts.cs` (istek kaydı, ileti), `Application/PromptBuilder.cs` (`UserFix` isteminde, maddenin klasöründe `dogrulama.md` varsa "Doğrulama raporu" satırı), `bridge/tests/**`, rapor, `bridge/README.md` (retry gövdesi).

Dokunulmaz: veritabanı şeması, `JobReason` ve `JobStatus` enum'ları, `FixBudget` sayımı (UserFix penceresi zaten sıfırlıyor), `mobile/**`, `src/**`, paket ve kilit dosyaları.

## Görevler

- [ ] **Görev 1, kural:** `RetryOf`'a isteğe bağlı not parametresi. Verify'dan Develop/UserFix'e dönüş kuralı. Birim testleri: fixable ve fixable olmayan Verify, maddesiz eski iş, Develop retry'ının değişmemesi, not kırpma.
- [ ] **Görev 2, uç:** retry gövdesi (yok, boş, geçersiz JSON, 2000 üstü), `MissingRepo` 409. Uç testleri, eşzamanlı iki retry'ın tek iş açması dahil.
- [ ] **Görev 3, istem:** `UserFix` isteminde doğrulama raporu satırı. Test: dosya varsa satır var, yoksa yok.
- [ ] **Görev 4, teslim:** `dotnet restore --locked-mode`, `dotnet build -warnaserror` (0 uyarı), `dotnet test`. Test sayısı önce ve sonra (taban `main`). Taslak PR, issue'ya tek satır, dur.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Köprü ve gerçek koşu çalıştırılmaz. Yeni paket yok. En çok bir düzeltme turu. Başlangıç ve bitiş saati rapora.

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar, sözleşmeye uyumu testlerden doğrular. `risk:orta`: aynı SHA için denetçi ACCEPT'i şart. Birleştirme Y-019.
