# SAĞLAYICI-1 sentetik koşu sonucu raporu

## Durum

Bitti. Bağımsız inceleme ve aynı teslim ucunda Windows doğrulaması bekleniyor. [Issue #176](https://github.com/aktasilyas/founder-os/issues/176)

## Kaldığı yer

`is/176-saglayici-1` dalı, doğrulanmış `origin/main` tabanı `e4131b303b402be9a6ce23521722962612152a48` üzerinden açıldı. Başlangıçta hazır gelen `work` kopyası `a88aa5f6ded1d416cea927c26ba83b00bae04686` üzerindeydi. Onaylı taban için ayrı ve temiz bir çalışma ağacı kullanıldı.

Plan blob’u `35253ce38f9043824b79aead25442746cc055e22`, hem onaylı plan commit’inde (`8581dc8ab059f75756ebfbac819f93f4fa15be3c`) hem uygulama tabanında doğrulandı. Bağımsız plan birleşmesi `81780254e95bc80f40009aa914ef82a9afbb32fb` ve onaylı plan commit’i uygulama tabanının ataları. [Plan PR #177](https://github.com/aktasilyas/founder-os/pull/177) · [Denetçi kabulü](https://github.com/aktasilyas/founder-os/pull/177#issuecomment-7303067978)

Y-027 ve Y-029 kayıtları ile #176’nın Sahiplik tablosu bu üç yol için kurucunun başlattığı tek Codex Cloud görevini gösteriyor. #176 platform kuyruğunda 1/3. Paralel Claude Code işi #171’in mobil kapsamı bu yollarla kesişmiyor. [Tek yazan kaydı](https://github.com/aktasilyas/founder-os/issues/6#issuecomment-7303223954) · [B1 başlangıç kaydı](https://github.com/aktasilyas/founder-os/issues/171#issuecomment-7303561375)

**Test edilen commit** `80ef4ce46af36442b44f627f487c16bbed32a333`. Ardındaki commit yalnız bu raporu ekler. Sıradaki adım, Claude CTO’nun teslim farkını incelemesi ve dört denetimi aynı PR ucunda kendi kopyasında çalıştırması.

## Kabul matrisi

| Sentetik vaka | Doğrulanan davranış |
|---|---|
| Zaman aşımı | Başarı biçimli sonuç olayından sonra gelen `TimeoutException` işi `Failed` bırakıyor. İş sonucu, kapı ve sonraki aşama oluşmuyor. Sonuç satırından önce zaman aşımı vakası da geçiyor. |
| İş iptali | Bekletilen sahte koşu iş kuyruğu üzerinden `runToken` ile iptal ediliyor. İş `Cancelled` oluyor. İş sonucu, kapı ve sonraki aşama oluşmuyor. |
| Sentetik kota hatası | `is_error: true` ve çıkış 0 ile iş `Failed` oluyor. İş sonucu, kapı ve sonraki aşama oluşmuyor. Sahte koşucu bir kez çağrılıyor. |
| Geçersiz veya eksik sonuç satırı | Ayrıştırıcı bozuk JSON sonuç satırını atlıyor ve atlanan satırı sayıyor. Geçerli sonuç satırı bulunmayan iki çıkış 0 senaryosunda da iş `Failed` oluyor. Sonuç, kapı ve sonraki aşama oluşmuyor. Mevcut çıkış 1 vakası da geçiyor. |
| Kısmi kullanım | Tek sonuç satırında geçerli `Int64` sayacı, maliyet alanı, süre ve tur sayısı korunuyor. Eksik sayaç, dizge türündeki sayaç ve `Int64` sınırını aşan sayaç sıfır oluyor. |

Mevcut başarılı aşama zinciri, başarılı sonuç ayrıştırması ve tam kullanımın hem ayrıştırılması hem işe kaydedilmesi odaklı koşuda da geçti.

## Ortam ve denetimler

Codex Cloud `founder-os`, Debian GNU/Linux 13.7 x86_64, .NET SDK `10.0.404`. Tek bağlı depo `aktasilyas/founder-os`, kaynak dal `main`. Y-027 için kısıtlı ağın uygulandığı ve paket yöneticileri ön ayarına ek olarak yalnız `api.nuget.org`, `builds.dotnet.microsoft.com`, `dot.net`, `dotnetcli.azureedge.net` ve `www.nuget.org` alanlarının tanımlandığı doğrulandı. Cloud yapılandırmasında sıfır ortam değişkeni, sır ve giden erişim kimliği kaydı vardı. Çalışma ve yayımlanmış ortam sürümleri eşleşti.

Dört denetim ve odaklı koşu `bridge/` içinde çalıştırıldı. Dört denetimin komut sonucu 4 geçti, 0 başarısız, 0 atlandı.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | Geçti |

| Test koşusu | Geçti | Başarısız | Atlandı | Toplam |
|---|---:|---:|---:|---:|
| Odaklı matris ve başarı regresyonları (`--filter`) | 13 | 0 | 0 | 13 |
| Tam çözüm | 1.230 | 0 | 3 | 1.233 |

Linux’ta atlanan mevcut Windows testleri `Job_add_failure_throws_containment_exception`, `Timeout_kills_and_throws` ve `Child_does_not_see_parent_canary_variable`.

## Plandan sapmalar

Kabul matrisi uygulandı. Fark, Sahiplik tablosundaki iki test dosyası ve bu rapordan oluşuyor.

## Sorunlar

VSTest, `VSTEST_ARTIFACTS_DIRECTORY` tanımlı olmadığı için geçici bir dizin kullandığını bildirdi. İki test koşusu da başarılı çıkış koduyla tamamlandı.

## Ertelenen bulgular

JSON olarak geçerli sonuç satırında eksik veya yanlış türde başarı işareti ayrı planın konusu. [SAĞLAYICI-2 #184](https://github.com/aktasilyas/founder-os/issues/184)

## İlyas’tan beklenen

Bağımsız inceleme ve Windows doğrulaması sonrasında teslim kararı.

## Mimara sorular

Açık soru yok.
