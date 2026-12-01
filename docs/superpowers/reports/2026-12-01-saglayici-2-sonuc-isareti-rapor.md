# SAĞLAYICI-2 sonuç işareti raporu

## Durum

Bitti. Teslim, Claude CTO’nun ayrı kopyadaki Windows denetimine ve denetçinin aynı SHA kabulüne hazır. [Issue #184](https://github.com/aktasilyas/founder-os/issues/184)

## Kaldığı yer

- Doğrulanmış taban `a61fc4abe4282d598330d5e95d4829326eded58e`. İlk uygulama isteğindeki `4c788048d9e168c43db69b973dd4e5c62bc9d6f4` tabanı ilerlediği için ilk ön kontrolde duruldu. Fark yalnız #178’in testi ve raporuydu. Onay bağı Y-029 ile yeni tabana taşındı ve `is/184-saglayici-2` ayrı çalışma ağacında açıldı. [Taban farkı](https://github.com/aktasilyas/founder-os/compare/4c788048d9e168c43db69b973dd4e5c62bc9d6f4...a61fc4abe4282d598330d5e95d4829326eded58e)
- `d4d1bf3fccb0e41847ae8d5e03a991359beb7495` plan blob’u üç noktada doğrulandı. Onaylı plan commit’i `46883f9ff0495c1f8ed1dc1cc50503ea7bea992d`, bağımsız birleşme `d73d909cdbd36c8679b70ce7c3dc7fa81c1ff99a` ve yeni uygulama tabanı. Onay commit’i ve bağımsız birleşme yeni tabanın ataları. [Plan PR #185](https://github.com/aktasilyas/founder-os/pull/185) · [Plan kabulü](https://github.com/aktasilyas/founder-os/pull/185#issuecomment-7303957009)
- #176 ve #178 kapandı. #184 için tek kurucu başlatması, kapasite ve izinli yollar çalışmaya dönmeden önce doğrulandı. [Platform kuyruğu](https://github.com/aktasilyas/founder-os/issues/6#issuecomment-7305072737) · [#178 kapanışı](https://github.com/aktasilyas/founder-os/issues/178#issuecomment-7305418621) · [#184 başlatması](https://github.com/aktasilyas/founder-os/issues/184#issuecomment-7305469834)
- Uygulama commit’i `ca0fb4212e8544f53c5bb0d33354634195312275`. Teslim ucu yalnız bu raporu ekler ve aynı denetimlerden geçti. Tam teslim SHA’sı PR gövdesinde kayıtlı.

## Kabul matrisi

| Vaka | Doğrulanan davranış |
|---|---|
| Boolean `false` ve `true` | Başarı ve hata olayları, metin fallback’i, oturum ve kullanım eşlemesi mevcut yoldan geçer. Depodaki on kayıtlı JSONL kapanışı dokuz `false` ve bir `true` içerir. |
| Eksik alan, null, string, sayı, nesne ve dizi | Ayrıştırıcı tek bir nihai hata olayı üretir. Olay sabit metin taşır. Ham sonuç, oturum ve kullanım alanları taşınmaz. |
| Geçersiz nihai kapanış ve çıkış 0 | Sahte koşucu ile iş `Failed` kalır. İşte sonuç gövdesi, kapı ve sonraki aşama oluşmaz. |
| Geçerli başarıdan sonra geçersiz nihai kapanış ve çıkış 0 | Mevcut son kapanış seçimi hatayı kullanır. Önceki geçerli sonuç olayı olay kaydında kalır. İş sonuç gövdesi ve kullanım kaydı yazılmaz, kapı ve sonraki aşama oluşmaz. |

Kanıt sentetik ve son kapanışı geçersiz olan koşularla sınırlı. Çoklu kapanışların bütünü, geçersiz kapanıştan sonra gelen geçerli kapanış ve canlı sağlayıcı davranışı bu koşularda ölçülmedi.

## Ortam ve denetimler

Codex Cloud `founder-os`, Debian GNU/Linux 13.7 x86_64, .NET SDK `10.0.404`, çalışma zamanı `10.0.15`. Ortama bağlı tek depo `aktasilyas/founder-os`, kaynak dal `main`. Çalışan ve yayımlanmış ortam sürümleri eşleşti. Ağ kısıtlaması etkin. Paket yöneticileri ön ayarına ek olarak `api.nuget.org`, `builds.dotnet.microsoft.com`, `dot.net`, `dotnetcli.azureedge.net` ve `www.nuget.org` tanımlıydı. Cloud yapılandırması ortam değişkeni, sır veya giden erişim kimliği içermiyordu.

Dört komut `bridge/` altında çalıştı. **4 geçti, 0 başarısız, 0 atlandı.**

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | Geçti |

Odaklı filtre `FullyQualifiedName~StreamJsonParserTests|FullyQualifiedName~JobWorkerTests`. Kırmızı koşu, doğrulanmış tabanda yalnız test değişiklikleriyle yapıldı. Başarısız sekiz vaka yeni regresyonlardı.

| Test koşusu | Geçti | Başarısız | Atlandı | Toplam |
|---|---:|---:|---:|---:|
| Odaklı kırmızı | 104 | 8 | 0 | 112 |
| Odaklı yeşil | 112 | 0 | 0 | 112 |
| Tam çözüm | 1.244 | 0 | 3 | 1.247 |

Linux’ta atlanan Windows testleri `Job_add_failure_throws_containment_exception`, `Timeout_kills_and_throws` ve `Child_does_not_see_parent_canary_variable`.

## Plandan sapmalar

Yok. Yalnız kullanım alanlarını sınayan iki yerel test girdisine açık boolean başarı işareti eklendi. Girdilerin kullanım beklentileri korundu.

## Sorunlar

- İlk test derlemesi, sentetik JSON dizesindeki bitişik ayraçlar için `CS9007` verdi. JSON satırları düzenlendi ve kırmızı koşunun derlemesi geçti.
- VSTest, `VSTEST_ARTIFACTS_DIRECTORY` tanımlı olmadığından geçici dizin kullandığını bildirdi. Nihai test komutları başarıyla tamamlandı.

## Ertelenen bulgular

Yok.

## İlyas’tan beklenen

Şu anda yok. Aynı teslim SHA’sında Claude CTO’nun bağımsız incelemesi, Windows’ta dört .NET denetimi ve denetçi ACCEPT’i bekleniyor.

## Mimara sorular

Açık soru yok.
