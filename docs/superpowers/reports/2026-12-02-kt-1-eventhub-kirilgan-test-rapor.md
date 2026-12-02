# KT-1 raporu: EventHub testinin zamanlamaya bağlı beklemesi

Plan: `docs/superpowers/plans/2026-12-02-kt-1-eventhub-kirilgan-test.md` · Issue #253 · Yetki Y-034 · Dal `is/253-kt-1-eventhub-test`

## Durum

Sürüyor.

## Kaldığı yer

- Son biten görev: Görev 2 (test düzeltmesi).
- Sıradaki: Görev 3 (deneme dalında 10 kopyalı Windows koşusu).
- Yarım iş: yok.

## Görev 1: neden (kanıt)

Düşen beş Windows işinin günlüğü okundu (koşu 46863304114, 46863339713, 46866885688 ve 46870337778'in iki denemesi):

| İş | Test süresi | Takım sonucu |
|---|---|---|
| 143397986607 | 12 sn | 1 düşen, 1.076 geçen (1 dk 58 sn) |
| 143398109118 | 16 sn | 1 düşen, 1.247 geçen (4 dk 31 sn) |
| 143410510588 | 14 sn | 1 düşen, 1.247 geçen (5 dk 8 sn) |
| 143422520868 | 11 sn | 1 düşen, 1.247 geçen (4 dk 19 sn) |
| 143426448039 | 16 sn | 1 düşen, 1.247 geçen (4 dk 22 sn) |

Beşinde de aynı yığın: `Koşul zamanında sağlanmadı.` — `EventHubTests.WaitUntil` (satır 303), çağıran `Replays_then_streams_live_without_duplicates` (satır 37). Aynı koşularda Linux işi yeşil.

Çıkarım, kanıtla:

- `EventHub.SubscribeAsync` (`bridge/src/FounderOs.Bridge/Application/EventHub.cs:105-108`) ve `SubscribeProjectAsync` (`:56-59`) canlı kanala ilk `await`'ten önce kaydolur. Derleyicinin ürettiği async yineleyicide bu kod ilk `MoveNextAsync` çağrısında eşzamanlı koşar; kayıt için başka bir koşul yoktur.
- Eski test aboneliği `Task.Run` ile havuza bırakıp kaydı 5 saniye yokluyordu. Düşen testlerin süresi (11–16 sn) 5 saniyelik sınırın çok üstünde: havuz görevi yüklü Windows koşucusunda (takım 4–5 dk, Linux'ta 22 sn) bu sürede başlamadı.
- Ürün kodunda hata kanıtı yok; `CHALLENGE` gerekmedi.

## Görev 2: düzeltme

`EventHubTests.cs`'te `WaitUntil(… == 1)` kullanan altı testin altısı da `Task.Run` + yoklama yerine dosya sonundaki testlerin kalıbıyla kuruldu:

- `StartReading`: sayıcı test iş parçacığında alınır, ilk `MoveNextAsync` çağrılır (kayıt eşzamanlı), abone sayısı 1 doğrulanır.
- Sonra olaylar yayınlanır; `ReadUntilAsync` olayları sırayla toplar, her okuma `AssertNextAsync` ile aynı `ReadTimeout` (10 sn) sınırıyla bekler.
- Sayıcı `await using` bloğunda kapanır; bitişte abone sayısı 0 doğrulaması korunur.
- `WaitUntil` kaldırıldı (kullanan kalmadı). Süre uzatma, `Skip`, yeniden deneme yok.

Doğrulanan davranış aynen: `[2, 3, 4, 5]`, `[1, 2, 3]`, `["2", "3", "Sıraya alındı", "4", "5"]` + GlobalId sırası ve yinelemesizlik, `["Sıraya alındı", "2", "3"]`, başka iş/proje olayının gelmemesi, bitişte abone sayısı 0. Test sayısı değişmedi (8 EventHub testi).

Yerel (Windows): `dotnet format --verify-no-changes` temiz, `dotnet build -warnaserror` 0 hata, EventHub testleri 5 koşuda 5 yeşil (8/8); bütün takım 1.248 geçen, 0 düşen (2 dk 7 sn).

## Görev 3: koşucuda kanıt

Bekliyor.

## Plandan sapmalar

- Plan "sırayı `AssertNextAsync` ile doğrula" diyor. Beklenen olayların bir kısmı (ör. depo yazdığı "Sıraya alındı") test içinde nesne olarak yok; bu yüzden aynı zaman aşımlı `MoveNextAsync` beklemesiyle olaylar toplanıp mevcut liste karşılaştırmaları aynen korundu. Bekleme mekanizması `AssertNextAsync` ile aynıdır.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
