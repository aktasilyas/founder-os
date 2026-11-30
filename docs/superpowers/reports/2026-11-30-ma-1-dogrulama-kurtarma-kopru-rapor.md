# MA-1 / doğrulama kurtarma, köprü — rapor

Plan: `docs/superpowers/plans/2026-11-30-ma-1-dogrulama-kurtarma-kopru.md` (blob `a52b0b13`). Issue: #119. Yetki: Y-017 (başlatma Y-011). Dal: `is/119-ma-1-dogrulama-kurtarma`. Taban: `a594fd1`.

## Durum

**Sürüyor.** Görev 1 ve 2 bitti.

## Kaldığı yer

- Son biten: Görev 2 (uç).
- Sıradaki: Görev 3 (istem).
- Yarım kalan: yok.

## Ölçüm

- Başlangıç: 30 Kasım 2026 10:04 (+03).
- Test sayısı, taban (`main`, `a594fd1`): 1056/1056.

## Plandan sapmalar

- Görev 2: `MissingRepo` denetimi yalnız `failed`/`cancelled` işte yapılır (bugünkü kirli ağaç denetimiyle aynı yer). `ResolveWorkDir` null dönerse (geçersiz kimlik) de `MissingRepo` döner; bugün bu durumda iş açılıp işçi tarafından düşürülüyordu. Öteki işler eskisi gibi `409 NotRetryable` alır (test: `Missing_repository_does_not_change_the_answer_for_a_job_that_cannot_be_retried`).
- Görev 2: gövde çerçevenin bağlamasıyla değil elle okunur; içerik türüne bakılmaz. Neden: eski istemci gövdesiz (`Content-Length: 0`) gönderiyor, telefonun içerik türü göndermeme ihtimali var; geçersiz JSON çerçevenin varsayılan 400'ü yerine `ErrorResponse` ile döner ("İstek gövdesi geçersiz.").

## Sorunlar

- Yok.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Yok (kabul mimarda; birleştirme Y-019).

## Mimara sorular

- Yok.
