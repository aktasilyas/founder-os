# C4 ders listesi üretici fikstürü raporu

## Durum

Bitti — İlyas'ın kabulünü bekliyor. Taslak teslim, aynı PR ucunda Claude CTO'nun bağımsız koşusunu ve denetçinin kabulünü bekliyor.

## Kaldığı yer

- #222'nin tek uygulama dilimi tamamlandı. Testlerin çalıştırıldığı fikstür commit'i `e78bbd08927a87123ade2530914a075ea7bdf02c`. Teslim ucuna bu rapor eklendi. `bridge/` ağacı iki commit'te birebir aynı.
- Uygulama dalı `is/222-c4-uretici-ders-fiksturu`, taban `a6f42ad8fd7926bac1c5be4e64620a14a1901929`. Onaylı plan blob'u `58eb5dec59858d428579d82b52558fbd330437cf`, kabul edilen commit `b9cea2d2793ccc8a12b368f8a4898f18a490a963`, Y-008 birleşmesi `ca3d8d3b3f2480dfe8e6f1d6d404eaf725956535`. [İş kaydı](https://github.com/aktasilyas/founder-os/issues/222) · [Plan kabulü](https://github.com/aktasilyas/founder-os/pull/224#issuecomment-7322109025)
- Ortak fikstür `bridge/tests/FounderOs.Bridge.Tests/Fixtures/c4-lessons.v1.json`, sürüm `v1`, blob `9e08821233821521fc0eedc316cfb3a0ea775295`. C4-T, fikstür `main`'e girdikten sonra aynı depo yoluna, sürüme ve teslim SHA'sına bağlanır. [Tüketici teyidi](https://github.com/aktasilyas/founder-os/issues/222#issuecomment-7320261085) · [Üretici teyidi](https://github.com/aktasilyas/founder-os/issues/222#issuecomment-7322616907)

## Fikstür

Beş üretici vakası geçerli boş yanıtı, iki ayrık kaynakla paket öneklerinin tek derste birleşmesini, aynı çiftin eşik altında kalmasını, ham bulgunun çıktıya taşınmamasını ve sıralanmış yedi adaydan ilk beşin dönmesini kapsıyor. Kaynaklar proje kimliğine göre ordinal ve özellik sırasına göre sayısal artan sırada. Ders sırası ayrık çift sayısı azalan, son görülme zamanı azalan ve eşitlikte normalize sabit ders metni ordinal.

Üç tüketici girdisi eksik sürüm, desteklenmeyen `v2` ve bilinmeyen kategori için hazır. İlk ikisi reddedilir. Sonuncusu gelen metni göstermeden “bilinmeyen ders” görünümüne düşer. Bunlar tüketici için sözleşme girdileridir. Mevcut `CompanyMemory.Lessons` sabit ders metinlerinden oluşan bir liste döndürüyor. Fikstürdeki v1 nesneleri üretici ve telefon için sonraki sözleşme adımlarında kullanılacak.

## Denetimler

Codex Cloud `founder-os`, Debian 13.7 x86_64, .NET SDK 10.0.404 ve çalışma zamanı 10.0.15. Ağ sınırlı, paket yöneticisi ön ayarı ile .NET ve NuGet alan adları etkin. Cloud yapılandırmasında özel ortam değişkeni, sır ve dış kimlik bağı yoktu.

| Komut | Sonuç |
|---|---|
| Depo kökünde `bash bridge/tests/restore-preflight.sh` | O7 ön denetimi geçti. İki proje kilitli olarak yeniden değerlendirildi. |
| `bridge/` içinde `dotnet restore --locked-mode -warnaserror` | Geçti. İki proje güncel. |
| `bridge/` içinde `dotnet format --verify-no-changes --no-restore` | Geçti. |
| `bridge/` içinde `dotnet build --no-restore -warnaserror` | Geçti. 0 uyarı, 0 hata. |
| `bridge/` içinde `dotnet test --no-build --no-restore --filter "FullyQualifiedName~JobWorkerPromptTests\|FullyQualifiedName~CompanyMemoryTests\|FullyQualifiedName~LessonCategoriesTests"` | 27 geçti, 0 başarısız, 0 atlandı. |

Sekiz JSON vakası ayrıca depo dışında çalıştırılan bir denetimle doğrulandı. Beş beklenen yanıt mevcut Domain kaynaklarındaki sabit metin, eşik ve sıralama kurallarına göre hesaplanan değerlerle eşleşti. Üç tüketici girdisinin JSON biçimi doğrulandı. Odaklı .NET testleri mevcut Domain ve istem davranışını kapsıyor.

## Plandan sapmalar

Onaylı dosya kapsamı ve test komutları korundu. O7 ön denetimi issue kaydına göre ayrıca çalıştırıldı.

## Sorunlar

İlk A58 denemesi varsayılan paket dizininde `Read-only file system : '<gizlendi>/.nuget/packages'` hatasıyla durdu. Tek elle restore müdahalesi, koşu kabuğunda `NUGET_PACKAGES` değerini Cloud'da önceden hazırlanmış paket dizinine ve normal restore için HTTP önbelleğini geçici dizine yönlendirmekti. A58 betiği kendi çağrıya özel HTTP önbelleğini kullandı. Sonraki A58 koşuları ve kilitli restore geçti. Bulut ayarları, NuGet yapılandırması ve kilit dosyaları korunarak doğrulandı.

Test çalıştırıcısı `VSTEST_ARTIFACTS_DIRECTORY` tanımlı olmadığı için geçici dizine geçtiğini bildirdi. Test çıkış kodu 0.

## Ertelenen bulgular

Telefonun sürüm reddi ve bilinmeyen kategori görünümü C4-T'nin doğrulamasına ait. Üretim uç noktası ve DTO uygulaması ayrı sözleşme işi.

## İlyas'tan beklenen

Claude CTO'nun bağımsız koşusu ve denetçinin aynı uçtaki kabulünden sonra teslimin kabulü.

## Mimara sorular

Açık soru yok.
