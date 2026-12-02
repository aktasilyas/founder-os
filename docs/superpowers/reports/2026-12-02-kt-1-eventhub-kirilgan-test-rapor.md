# KT-1 raporu: EventHub testinin zamanlamaya bağlı beklemesi

Plan: `docs/superpowers/plans/2026-12-02-kt-1-eventhub-kirilgan-test.md` · Issue #253 · Yetki Y-034 · Dal `is/253-kt-1-eventhub-test`

## Durum

Takıldı — Görev 3 kabulü tutmadı (10 Windows işinin 5'i düştü); plan ile koşucu gerçeği çelişiyor, `CHALLENGE` yazıldı.

## Kaldığı yer

- Son biten görev: Görev 2 (test düzeltmesi), commit `5606602`. Görev 3 koşuldu, kabul tutmadı.
- Sıradaki: mimarın `CHALLENGE` yanıtı (aşağıdaki seçenekler). Yanıt gelmeden ikinci deneme yapılmaz.
- Yarım iş: yok. Deneme PR #256 kapatıldı, `deneme/253-kt1-10x` dalı silindi. Taslak PR #255 açık.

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

Deneme dalı `deneme/253-kt1-10x` (HEAD `230ce88`): düzeltme HEAD `5606602` + GP-02 HEAD `5be544c` birleşimi, yalnız bu dalda `ci-kopru-windows` 10 kopyalı matris. Deneme PR #256 (birleştirilmedi, kapatıldı). Koşu: https://github.com/aktasilyas/founder-os/actions/runs/46875232335 — sonuç **başarısız**. Actions: koşu süresi 7 dk 4 sn, işlerin toplamı ~61 dk (Windows çoğunluk).

| Kopya | Sonuç |
|---|---|
| 3, 4, 6, 8, 10 | yeşil, 1.248 geçen |
| 1, 2, 5, 7, 9 | 1 düşen, 1.247 geçen |
| Linux | yeşil, 1.245 geçen, 3 atlanan (22 sn) |

Beş düşüşün beşi aynı: `EventHubTests.Events_of_other_jobs_are_not_delivered`, `System.TimeoutException` — `ReadUntilAsync` içindeki `WaitAsync(ReadTimeout)` (10 sn), test süresi 11–20 sn. Asıl hedef `Replays_then_streams_live_without_duplicates` 10 kopyanın 10'unda geçti (0,1–0,4 sn): kayıt beklemesi düzeltmesi tuttu. Yeni düşüş ayrı bir mekanizma: ilk canlı okumanın devamı zamanlanamıyor.

On TRX'in hepsinde (`trx-windows`, `trx-windows-2…10`) EventHub sınıfının ikinci testi (`Events_of_other_jobs…`) koşunun ~9.–25. saniyesinde başlıyor ve geçtiği kopyalarda bile 6–16,5 sn sürüyor; ardından gelen testler koşunun ~25.–45. saniyesinde yine 1 saniyenin altına iniyor. Gözlenen açlık penceresi koşunun yaklaşık 10.–35. saniyesi; sonrasında yalnız gerçek `git`/süreç testleri yavaş (5–20 sn), öteki testler normal.

TRX zaman çözümlemesi (kopya 7, `trx-windows-7`): düşen test 14,5–33,0 sn arasında koştu ve 356 testle çakıştı. Aynı pencerede normalde 1 saniyenin altındaki testler 20–60 sn sürdü: `JobWorkerTests.Two_clean_items_merge_on_their_own_with_real_git` 61,8 sn, `ProjectEndpointsTests.Detail_carries_…` 55,8 sn, `ProjectScaffolderTests.Placeholders_…` 43,9 sn, `GitCliClientTests.Index_filled_…` 41,4 sn, `ProcessCommandRunnerTests.Runs_without_shell_…` 29,4 sn, `PairingServiceTests.Concurrent_redeems_…` 23,2 sn. Koşunun yaklaşık 10.–35. saniyesinde test süreci onlarca saniye boyunca async devamlarını çalıştıramıyor (iş parçacığı havuzu ya da xUnit 2.5.3'ün sınırlı `MaxConcurrencySyncContext`'i aç kalıyor; hangisi olduğu doğrulanmadı). Öteki testler yalnız yavaşlıyor, EventHub testleri sabit okuma sınırı taşıdığı için düşüyor.

## Plandan sapmalar

- Plan "sırayı `AssertNextAsync` ile doğrula" diyor. Beklenen olayların bir kısmı (ör. depo yazdığı "Sıraya alındı") test içinde nesne olarak yok; bu yüzden aynı zaman aşımlı `MoveNextAsync` beklemesiyle olaylar toplanıp mevcut liste karşılaştırmaları aynen korundu. Bekleme mekanizması `AssertNextAsync` ile aynıdır.

## Sorunlar

- Açık: plan görev 2 kalıbı (ilk `MoveNextAsync` test iş parçacığında) kayıt beklemesini kaldırdı ama canlı okumanın kendisi de bir devamın zamanlanmasına bağlı; koşunun ~10.–35. saniyesindeki açlık 10 saniyeyi aşıyor. Hata metni: `System.TimeoutException : The operation has timed out.` — `EventHubTests.ReadUntilAsync` (satır 269), çağıran `Events_of_other_jobs_are_not_delivered` (satır 75). Bu, planın "Yalnız süreyi uzatmak çözüm değildir" yasağıyla ve "10'un 10'u yeşil" kabulüyle yazma kapsamı içinde çözülemiyor görünüyor; tahminle ikinci deneme yapılmadı.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

`CHALLENGE` (issue #253). Seçenekler:

1. **EventHub testlerini paralel olmayan bir koleksiyona al (önerim; R1 olarak).** `EventHubTests.cs` içinde `[CollectionDefinition(..., DisableParallelization = true)]` + `[Collection(...)]`. xUnit 2.5.3 böyle bir koleksiyonu bütün paralel koleksiyonlar bittikten sonra, tek başına koşar. Yerelde doğrulandı (commit edilmedi): tam takım 1.248 geçen; EventHub testleri 125,95–126,07. saniyede, öteki bütün testler 125,95. saniyede bitmiş, çakışan test 0. Böylece açlık penceresinin dışına çıkar. Yazma kapsamı içinde kalır (Y-034'ün tek düzeltme turu); görev 2 kalıbı korunur, süre uzatma yoktur. Kabul yine 10 kopyalı deneme koşusuyla.
2. **Açlığın kaynağını düzelt (izleyen iş).** Koşunun başındaki 20–60 sn'lik yavaşlamanın kaynağı (ör. `RetryEndpointTests`'teki `GetAwaiter().GetResult()` + `Thread.Sleep` beklemesi, gerçek `git`/süreç başlatan testler). Yazma kapsamı dışında; ayrı plan ve yetki ister.
3. **Okuma sınırını yalnız asılma koruması olarak büyüt** (ör. 60 sn). Plan bunu tek başına yasaklıyor; mimar kararı gerekir.
