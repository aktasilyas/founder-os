# AKIŞ-1 imleçten yeniden bağlanma raporu

## Durum

Bitti. Teslim, Claude CTO’nun bağımsız incelemesi ve aynı SHA’da Windows denetimi için taslak PR’da. [Issue #178](https://github.com/aktasilyas/founder-os/issues/178)

## Kaldığı yer

- Uygulama dalı `is/178-akis-1-kursorden-yeniden-baglanma`, doğrulanmış `origin/main` tabanı `4c788048d9e168c43db69b973dd4e5c62bc9d6f4` üzerinden açıldı. Cloud’un hazır çalışma kopyası `64e8a0aec55e6057d910d194ca14787644c9d492` üzerindeydi. Onaylı taban için ayrı ve temiz bir çalışma ağacı kullanıldı.
- `937728e710516a4230251c68a1d8909f97a78bf9` plan blob’u üç noktada aynıydı. Onaylı plan commit’i `dabd671bfa39387300bde7b2faa687114f128f3a`, bağımsız birleşme `6e2ceb8d6c61cbdd2de15aacfc35ff5788c2d87d` ve uygulama tabanı. Onaylı plan commit’i bağımsız birleşmenin, birleşme de uygulama tabanının atası. [Plan PR #180](https://github.com/aktasilyas/founder-os/pull/180) · [Denetçi kabulü](https://github.com/aktasilyas/founder-os/pull/180#issuecomment-7303070872)
- Platform kuyruğunda #179 tamamlandı ve #178 sıradaki tek Codex Cloud görevi olarak kaydedildi. Issue’nun Sahiplik tablosu ve kurucunun başlattığı bu oturumun tek yazan kaydı doğrulandı. Uzak uygulama dalı başlangıçta yoktu. [Platform kuyruğu](https://github.com/aktasilyas/founder-os/issues/6#issuecomment-7305072737) · [#179 kapanışı](https://github.com/aktasilyas/founder-os/issues/179#issuecomment-7304930119) · [Başlatma kaydı](https://github.com/aktasilyas/founder-os/issues/178#issuecomment-7305145559)
- Testleri ekleyen commit `5cd30c40d4604f5106dcd808b48c8062569f2e82`. Teslim ucu yalnız bu raporu ekler ve aynı denetimlerden geçti. Teslim SHA’sı PR gövdesinde kayıtlı.

## Kabul matrisi

| Vaka | Doğrulanan davranış |
|---|---|
| İş akışı | İlk aboneliğin tükettiği `Seq` imleciyle yeni `EventHub` örneğine bağlanıldı. Abonelik kapalıyken depoya yazılan iki olay sırayla ve birer kez geldi. İmleçteki olay tekrarlanmadı. |
| Proje akışı | İlk aboneliğin tükettiği `GlobalId` imleci kullanıldı. Hedef projenin iki işinden gelen olaylar `GlobalId` sırasıyla ve birer kez geldi. İmleçteki olay ve araya yazılan diğer proje olayı akışta görünmedi. |
| Ek olay ve iptal | Her iki akışta da iki depo olayının ardından doğrudan belirleyici canlı işaret geldi. Sonraki `MoveNextAsync` beklerken belirteç iptal edildi. Okuma `OperationCanceledException` ile bitti ve `DisposeAsync` öncesinde abone sayısı sıfır görüldü. |

Her iki test de aynı geçici SQLite veritabanına bağlı yeni `EventHub` örneği kullanır. Süre sınırları yalnız takılmayı önler. Kanıt, süreç içindeki sentetik yeniden bağlantıyı kapsar.

## Ortam ve denetimler

Codex Cloud `founder-os`, Debian GNU/Linux 13.7 x86_64, .NET SDK `10.0.404`, .NET çalışma zamanı `10.0.15`. Ortama bağlı tek depo `aktasilyas/founder-os`, kaynak dal `main`. Çalışan ve yayımlanmış ortam sürümleri eşleşti. Ağ kısıtlaması etkin. Paket yöneticileri ön ayarına ek olarak yalnız `api.nuget.org`, `builds.dotnet.microsoft.com`, `dot.net`, `dotnetcli.azureedge.net` ve `www.nuget.org` tanımlıydı. Cloud yapılandırmasında ortam değişkeni, sır veya giden erişim kimliği kaydı yoktu.

Dört komut `bridge/` içinde çalıştı. **4 geçti, 0 başarısız, 0 atlandı.**

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı ve 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | Geçti |

| Test koşusu | Geçti | Başarısız | Atlandı | Toplam |
|---|---:|---:|---:|---:|
| Odaklı `EventHubTests` (`--filter FullyQualifiedName~EventHubTests`) | 8 | 0 | 0 | 8 |
| Tam çözüm | 1.236 | 0 | 3 | 1.239 |

Linux’ta atlanan Windows testleri `Job_add_failure_throws_containment_exception`, `Timeout_kills_and_throws` ve `Child_does_not_see_parent_canary_variable`.

## Plandan sapmalar

Yok. Teslim farkı `EventHubTests.cs` ve bu rapordan oluşur.

## Sorunlar

- NuGet denetiminin varsayılan HTTP önbelleği salt okunur olduğu için ilk derlemede `NU1900` ve `NU1905` görüldü. Artımlı geri yükleme bu uyarıları üretilmiş proje önbelleğinden yineledi. Yalnız komut sürecinde yazılabilir geçici `NUGET_HTTP_CACHE_PATH` kullanıldı ve kilitli geri yükleme bir kez yeniden hesaplandı. Ardından dört komut, NuGet denetimi etkin olarak geçti.
- VSTest, `VSTEST_ARTIFACTS_DIRECTORY` tanımlı olmadığından geçici dizin kullandığını bildirdi. Test koşuları başarılı çıkış koduyla tamamlandı.

## Ertelenen bulgular

Yok.

## İlyas’tan beklenen

Bağımsız inceleme sonrasında teslim kararı.

## Mimara sorular

Açık soru yok.
