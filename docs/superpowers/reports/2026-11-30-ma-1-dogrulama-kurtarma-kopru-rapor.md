# MA-1 / doğrulama kurtarma, köprü — rapor

Plan: `docs/superpowers/plans/2026-11-30-ma-1-dogrulama-kurtarma-kopru.md` (blob `a52b0b13`). Issue: #119. Yetki: Y-017 (başlatma Y-011). Dal: `is/119-ma-1-dogrulama-kurtarma`. Taban: `a594fd1`.

## Durum

**Bitti — İlyas'ın kabulünü bekliyor.** Dört görev tamam; taslak PR #122. Kabul mimarda (risk:orta: aynı SHA için denetçi ACCEPT'i de gerekir).

## Kaldığı yer

- Son biten: Görev 4 (teslim); Görev 1 `882a20a`, Görev 2 `38305bd`, Görev 3 `3cebf3f`.
- Sıradaki: mimar ve denetçi incelemesi; birleştirme Y-019.
- Yarım kalan: yok.

## Ölçüm

- Başlangıç: 30 Kasım 2026 10:04 (+03).
- Bitiş: 30 Kasım 2026 10:25 (+03); yaklaşık 21 dk (tahmin 45–60 dk).
- Test sayısı: taban (`main`, `a594fd1`) 1056/1056; son 1087/1087 (+31). `dotnet restore --locked-mode` temiz, `dotnet build -warnaserror` 0 uyarı 0 hata, `dotnet format --verify-no-changes` temiz.
- Düzeltme turu: yok.

## Plandan sapmalar

- Görev 2: `MissingRepo` denetimi yalnız `failed`/`cancelled` işte yapılır (bugünkü kirli ağaç denetimiyle aynı yer). `ResolveWorkDir` null dönerse (geçersiz kimlik) de `MissingRepo` döner; bugün bu durumda iş açılıp işçi tarafından düşürülüyordu. Öteki işler eskisi gibi `409 NotRetryable` alır (test: `Missing_repository_does_not_change_the_answer_for_a_job_that_cannot_be_retried`).
- Görev 2: gövde çerçevenin bağlamasıyla değil elle okunur; içerik türüne bakılmaz. Neden: eski istemci gövdesiz (`Content-Length: 0`) gönderiyor, telefonun içerik türü göndermeme ihtimali var; geçersiz JSON çerçevenin varsayılan 400'ü yerine `ErrorResponse` ile döner ("İstek gövdesi geçersiz.").
- Görev 3: plan "dosya varsa satır var, yoksa yok" testini istiyor; denetçinin bağlayıcı 4. sınırı ise `PromptBuilder`'ın saf kalmasını, sabit göreli yolun "varsa oku" diye eklenmesini ve yeni dosya okuması olmamasını istiyor. Sınıra uyuldu: `UserFix` isteminde her zaman `Doğrulama raporu (varsa oku): <klasör>/dogrulama.md` satırı var (kapı kararıyla açılan `UserFix` dahil; dosya yoksa ajan okumaz). Test: satır `UserFix`'te var, `Initial` ve `ReviewFix`'te yok.
- Görev 1: `UserFix` işinin modeli boş (varsayılan geliştirme modeli); düşen doğrulama işinin modeli taşınmaz. Dal düşen işin dalıdır; dal boşsa yeni dal uydurulmaz (işçi düzeltme turunda dala yalnız geçer, açmaz).
- Görev 2: uç testleri işçinin açılış kurtarmasıyla yarışmasın diye kurulumda başka bir projenin bekletilen işinin koşmaya başlaması beklenir (ilk tam koşuda bu yarış yüzünden bir uç testi düştü; düzeltildi; düzeltmeden sonraki tam koşu 1087/1087 yeşil, uç testleri ayrıca iki kez yeşil). Senaryo gerçek akışa göre kuruldu: Verify düşer, VerifyFix, Verify yine düşer.

## Sorunlar

- Çözüldü: `RetryEndpointTests.Invalid_body_is_400_and_creates_no_job(body: "[1, 2]")` tam koşuda bir kez düştü, yalnız koşunca geçti. Neden: işçinin açılış kurtarması yük altında geç koşup depoya doğrudan yazılan işleri ilerletebiliyordu. Kurulum kurtarmanın bitmesini bekleyecek biçimde düzeltildi.

## Ertelenen bulgular

- `JobWorkerTests.Recovery_survives_a_refused_interrupted_save_and_keeps_serving(kind: "containment")` ilk tam koşuda bir kez düştü; sonraki üç tam koşuda ve yalnız koşulduğunda geçti. Bu işin değiştirmediği bir yolda; kararsız test adayı.

## İlyas'tan beklenen

- Yok (kabul mimarda; birleştirme Y-019).

## Mimara sorular

- Yok.
