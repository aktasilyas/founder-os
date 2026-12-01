# A58-1 kilitli NuGet restore ön denetimi raporu

## Durum

Bitti. Taslak teslim İlyas'ın kabulünü ve Claude CTO'nun aynı teslim SHA'sındaki Windows .NET denetimini bekliyor.

## Kaldığı yer

- Son biten görev #209, ön denetim ve geliştirici yönergeleri. Uygulama ve Linux doğrulama commit'i `c3be61951e4f22c9e8a3b9152cd6c235c170f895`.
- Taban `898c329bf466b4a3b1ab64c7e8f77c84ff0e21ce`. Plan blob'u `a9bd76ac5895b7cf01b85218af20090a3b76ad78`. Bağımsız plan birleşmesi `7d9645277fb7ad9d07598256ae0d8493797fe079`.
- Sıradaki adım, Claude CTO'nun teslim farkını incelemesi ve aynı uçta Windows doğrulamasını kaydetmesi.

## Denetimler

Codex Cloud `founder-os`, Debian 13.7 x86_64, .NET SDK `10.0.404`, çalışma zamanı `10.0.15`. Komutlar yukarıdaki uygulama commit'inde çalıştırıldı.

| Komut | Sonuç |
|---|---|
| Depo kökünden `bash -n bridge/tests/restore-preflight.sh` | Geçti. |
| Depo kökünden `bash bridge/tests/restore-preflight.sh` | İki proje kilitli olarak yeniden değerlendirildi. |
| `bridge/` içinde `dotnet format --verify-no-changes --no-restore` | Geçti. |
| `bridge/` içinde `dotnet build --no-restore -warnaserror` | Geçti. 0 uyarı, 0 hata. |
| `bridge/` içinde `dotnet test --no-build --no-restore` | 1.245 geçti, 0 başarısız, 3 `WindowsFact` atlandı. |

### Sentetik regresyon

Tabanın ayrı bir Git arşivi kopyasında devralınan HTTP önbelleğine yazma izni kaldırıldı. İki projenin `project.assets.json` dosyasına sentetik `NU1900` ve `NU1905` tanıları eklendi.

| Vaka | Gözlenen sonuç |
|---|---|
| Yazılabilir önbellekle artımlı `dotnet restore --locked-mode` | Her iki projede `NU1900` ve `NU1905` kaldı. |
| Ön denetim, çözüm dışındaki çalışma dizini ve göreli `TMPDIR` | İki projede restore tanısı sayısı 2'den 0'a indi. Devralınan önbelleğin içeriği ve izinleri, paket kilitleri ve `nuget.config` birebir doğrulandı. Koşunun geçici önbelleği silindi. |
| Yazılamayan geçici kök | Çıkış kodu 1. `dotnet` çağrılmadı. |
| Sentetik audit hatası | `NU1900` tanısı ve çıkış kodu 42 korundu. Geçici önbellek silindi. Derleme zinciri durdu. |
| Güvenlik açığı verisi sunmayan yerel sentetik audit kaynağı | NuGet `NU1905` hatası ve çıkış kodu 1 üretti. Geçici önbellek silindi. Derleme zinciri durdu. |

### Windows doğrulaması

Claude CTO aynı teslim SHA'sında README'deki PowerShell adımlarını çalıştıracak. Linux sayıları yukarıda kayıtlıdır.

## Plandan sapmalar

Doğrulama kapsamı planla uyumlu. README'nin SDK ve çalışma zamanı satırı `global.json` ve `net10.0` hedefiyle eşitlendi.

## Sorunlar

İlk sentetik denemede, çalışma dizini değiştikten sonra MSBuild göreli `TMPDIR` yolunu çözemedi ve `MSB1025` ile çıktı. Betik geçici kökü çağıranın çalışma dizininde çözüp restore alt sürecine mutlak yolu aktarıyor. Göreli yol ve boşluk içeren dizinle tekrar koşusu geçti.

## Ertelenen bulgular

Üç Windows testi ve PowerShell yönergesinin çalıştırılması Windows denetiminde kaydedilecek.

## İlyas'tan beklenen

Bağımsız Windows denetiminden sonra kabul.

## Mimara sorular

Açık soru yok.
