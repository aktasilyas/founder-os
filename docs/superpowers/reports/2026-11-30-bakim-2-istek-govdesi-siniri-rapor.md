# BAKIM-2 uygulama raporu

## Durum

Sürüyor. Taban `1d468d1`, iş dalı `is/144-bakim-2`.

## Kaldığı yer

Görev 1 bu commit'te tamamlandı. Sırada Görev 2, Kestrel sınırı ve retry okuma hatası.

`Content-Length` 262144 baytı aşınca ara katman gövdeyi okumadan 413 ve `{"error":"İstek gövdesi çok büyük."}` döndürüyor. Testler belirteçli ve belirteçsiz büyük proje isteklerini, belirteçsiz eşleştirmeyi, tam sınırı, 8000 karakterlik Türkçe fikirle proje açmayı ve normal boyutta belirteçsiz proje isteğinin 401 yanıtını kapsıyor.

## Doğrulama

.NET SDK 10.0.404, Codex Cloud Linux.

| Koşu | Geçen | Başarısız | Atlanan | Toplam |
| --- | ---: | ---: | ---: | ---: |
| Değişiklik öncesi, tam paket | 1148 | 0 | 3 | 1151 |
| Görev 1, ara katmandan önce yeni testler | 3 | 3 | 0 | 6 |
| Görev 1, ara katmandan sonra tam paket | 1154 | 0 | 3 | 1157 |

Başlangıçta `dotnet restore --locked-mode`, Görev 1'den sonra `dotnet build -warnaserror`, `dotnet format --verify-no-changes` ve `dotnet test FounderOs.Bridge.sln` geçti.

## Plandan sapmalar

Yok.

## Sorunlar

İlk test koşusunda büyük gövdeler için beklenen 413 yerine 201, 401 ve 403 döndü. Ara katman eklendikten sonra üç test de geçti.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
