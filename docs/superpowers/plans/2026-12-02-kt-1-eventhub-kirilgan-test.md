# KT-1: EventHub testinin zamanlamaya bağlı beklemesi

**Amaç:** `EventHubTests.Replays_then_streams_live_without_duplicates` Windows koşucusunda dokuz koşunun beşinde düştü. Test düzelmeden GP-02 (PR #246) güncel `main` üzerinde yeşil koşu alamıyor. Bu plan yalnız o kırılganlığı giderir.

**Kaynak:** kurucu kararı, 2 Aralık 2026 ("1, testi düzelt"). Yetki: Y-034. Sınıf: `risk:orta`.

## Kanıt

- Düşen koşular: 46863304114, 46863339713, 46866885688, 46870337778 (iki deneme). Hata: "Koşul zamanında sağlanmadı", `EventHubTests.cs:303` (`WaitUntil`), çağrı satırı 37.
- Aynı koşularda Linux yeşil. Windows'ta bütün takım 4 dk 24 sn, Linux'ta 22 sn sürüyor.
- Test, aboneliği `Task.Run` ile başlatıp abone sayısının 1 olmasını 5 saniye yokluyor. Kayıt `SubscribeAsync`'in ilk `MoveNextAsync` çağrısında, ilk `await`'ten önce yapılır; yani bekleme yalnız iş parçacığı havuzunun görevi ne zaman başlattığına bağlıdır.
- Çıkarım (doğrulanmadı): yüklü koşucuda görev 5 saniye içinde başlamıyor. Ürün kodunda (`EventHub.cs`) hata olduğuna dair kanıt yok.

## Kapsam

Yalnız `bridge/tests/FounderOs.Bridge.Tests/Application/EventHubTests.cs` ve bu işin raporu. `bridge/src/**`, `.github/**`, öteki testler ve yönetim dosyaları değişmez.

## Görevler

1. **Nedeni doğrula.** Yukarıdaki koşuların günlüğünden düşen satırı, süreyi ve yığını oku; çıkarımı rapora kanıtla yaz. Neden ürün kodundaysa (`EventHub.cs`) dur ve `CHALLENGE` yaz; bu plan ürün kodunu değiştirmez.
2. **Testi zamandan bağımsız yap.** Aboneliği havuz görevine bırakıp yoklamak yerine, dosyanın sonundaki testlerin kullandığı kalıpla kur: sayıcıyı test iş parçacığında al, ilk `MoveNextAsync` çağrısını yap (kayıt eşzamanlı olur), sonra yayınla ve sırayı `AssertNextAsync` ile doğrula. Aynı `WaitUntil(… == 1)` kalıbını kullanan öteki beş çağrıya (satır 68, 97, 129, 167, 196) aynı düzeltmeyi uygula.
3. **Koşucuda kanıtla.** Düzeltme dalı ile `is/244-gp-02-kopru-ci` dalını birleştiren bir deneme dalı aç; yalnız o dalda `ci-kopru-windows` işini 10 kopyalı matrise çevir; birleştirilmeyen bir deneme PR'ı ile koştur. Sonra PR'ı kapat ve dalı sil.

## Yasaklar

- Yalnız süreyi uzatmak çözüm değildir. `Skip`, yeniden deneme niteliği, testi silme, birleştirme ya da platforma göre koşulsuz bırakma yok.
- Doğrulanan davranış aynen kalır: aynı olay sırası (`[2, 3, 4, 5]` ve ötekiler), yineleme ve boşluk yokluğu, bitişte abone sayısı 0.
- Test sayısı değişmez: Linux 1.245 geçen ve 3 atlanan, Windows 1.248 geçen.

## Kabul

- Deneme koşusunda 10 Windows işinin 10'u yeşil, her birinde 1.248 geçen; Linux 1.245 geçen ve 3 atlanan. Bir tanesi bile düşerse iş bitmemiştir.
- `dotnet format --verify-no-changes` ve `dotnet build -warnaserror` temiz (`bridge/AGENTS.md`).
- Fark yalnız kapsamdaki test dosyası ve rapordur.
- Kayıt: düzeltme HEAD'i, birleştirilen GP-02 HEAD'i (`5be544c`), deneme koşusunun bağlantısı, Actions dakikası.

## Sonra

Düzeltme `main`'e girince PR #246 güncel `main` üzerinde yeniden koşturulur; yeşil dönerse kurucu birleştirir ve GP-03 (#252) başlar.
