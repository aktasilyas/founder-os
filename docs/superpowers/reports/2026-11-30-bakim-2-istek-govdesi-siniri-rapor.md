# BAKIM-2 uygulama raporu

## Durum

Bitti. Mimarın incelemesi ve Windows test koşusu bekleniyor. Taban `1d468d1`, iş dalı `is/144-bakim-2`.

## Kaldığı yer

Görev 1 `2c3d8c8` commit'inde, Görev 2 `7129ff2` commit'inde tamamlandı. Son doğrulama bu rapora işlendi. Teslim taslak PR üzerinden yapılıyor.

`Content-Length` 262144 baytı aşınca ara katman gövdeyi okumadan 413 ve `{"error":"İstek gövdesi çok büyük."}` döndürüyor. Testler belirteçli ve belirteçsiz büyük proje isteklerini, belirteçsiz eşleştirmeyi, tam sınırı, 8000 karakterlik Türkçe fikirle proje açmayı ve normal boyutta belirteçsiz proje isteğinin 401 yanıtını kapsıyor.

Kestrel'in gövde sınırı 262144 bayt. Uzunluğu baştan bilinmeyen, örneğin parçalı gövdelerde Kestrel sınırı okuma sırasında uygular. `retry` ucu gövdeyi okurken 413 alırsa aynı JSON yanıtını döndürür ve iş oluşturmaz. TestServer'da 413 atan bir akışla bu davranış doğrulandı. Gövdesiz `retry`, GET ve SSE testleri de geçti. Kestrel'in parçalı gövdeyi okurken uyguladığı sınır TestServer ile doğrulanamaz. Doğrulama test sunucusu ve sahte ajanla yapıldı.

## Doğrulama

.NET SDK 10.0.404, Codex Cloud Linux.

| Koşu | Geçen | Başarısız | Atlanan | Toplam |
| --- | ---: | ---: | ---: | ---: |
| Değişiklik öncesi, tam paket | 1148 | 0 | 3 | 1151 |
| Görev 1, ara katmandan önce yeni testler | 3 | 3 | 0 | 6 |
| Görev 1, ara katmandan sonra tam paket | 1154 | 0 | 3 | 1157 |
| Görev 2, uygulama öncesi yeni retry testi | 0 | 1 | 0 | 1 |
| Görev 2, uygulama sonrası tam paket | 1155 | 0 | 3 | 1158 |
| Görev 3, teslim öncesi tam paket | 1155 | 0 | 3 | 1158 |

Teslimde `dotnet restore --locked-mode`, `dotnet build -warnaserror` (0 uyarı ve 0 hata), `dotnet format --verify-no-changes` ve `dotnet test FounderOs.Bridge.sln` geçti. Atlanan üç test Windows gerektiriyor.

## Plandan sapmalar

Yok.

## Sorunlar

İlk test koşusunda büyük gövdeler için beklenen 413 yerine 201, 401 ve 403 döndü. Ara katman eklendikten sonra üç test de geçti.

Yeni `retry` testi uygulamadan önce 413 aldı ve yanıtı JSON olarak okumaya çalışırken `JsonReaderException` (`'M' is an invalid start of a value.`) ile düştü. Uç gövde okuma hatasını yakaladıktan sonra test geçti.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
