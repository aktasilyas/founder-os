# SIR-1: kalıcı ortamdaki sırların ad ve kapsam envanteri

Plan: `docs/superpowers/plans/2026-11-29-sir-envanteri-salt-okunur.md` (r2, blob `76be6475`). Issue: #90. Yetki: Y-023 (K-039). Yapan: mimar (CTO), kendi Code oturumunda, kurucunun o oturumdaki açık başlangıcıyla ("Evet, başla"; 29 Kasım 2026). Taban: `main` `03923ee`.

Bu belge yalnız envanterdir. Hiçbir değer okunmadı, karşılaştırılmadı, uzunluğu ya da özeti alınmadı. Sırların ortamda bulunması sızıntı kanıtı değildir. Hesap adı, kullanıcı yolu ve adres yazılmadı.

## Okumalar ve kullanılan çağrılar

| # | Okuma | Çağrı | Değer döndürür mü |
|---|---|---|---|
| 1 | Kalıcı kullanıcı ortamı | `[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $false).GetValueNames()` | Hayır; yalnız ad dizisi. `GetValue` çağrılmadı; anahtar salt okunur açıldı |
| 2 | Kalıcı makine ortamı | `[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment', $false).GetValueNames()` | Hayır; aynı |
| 3 | Süreç ortamı (bu oturum) | **yapılmadı** | Windows'ta süreç ortamını okuyan çağrıların hepsi adlarla birlikte değerleri de döndürür; denetçinin T2 uygulama notu gereği kullanılmadı (aşağıda "Ölçülemedi") |
| 4 | Depo içi tüketim | `git grep -n -o -I -F <ad> 03923ee -- bridge mobile` | Hayır; `-o` yalnız eşleşen adı basar, satır metnini basmaz. Sabit commit'in izlenen dosyaları; `bridge/` ve `mobile/` altında izlenen sembolik bağ yok (0) |

Okuma 1 ve 2'de adlar betik içinde desenle süzüldü (token, key, secret, pass, cred, auth, proxy, oauth, api; büyük/küçük harf duyarsız); çıktıya yalnız desene uyan adlar ve sayılar alındı. Yönetici, kimlik ya da güvenlik istemi çıkmadı. Dur koşulu oluşmadı: desene uyan bütün adlar önceden kayıtlı (PoC-A ölçüm belgesi), yeni ya da bilinmeyen ad yok.

## Envanter

| Ad | Kalıcı kullanıcı | Kalıcı makine | Depoda geçtiği yer (dosya:satır; metin alınmadı) | Sınıf |
|---|---|---|---|---|
| `Bridge__Token` | **var** | yok | kaynak: `bridge/src/FounderOs.Bridge/Api/BearerTokenMiddleware.cs:7`, `bridge/src/FounderOs.Bridge/Application/BridgeOptions.cs:58`; test: `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/ChildEnvironmentTests.cs:14,66`; belge: `bridge/README.md:10,16,30,133`, `bridge/spike/F0-2.md:32`, `bridge/spike/F0-2b-PoC-A.md:26,114`. Yapılandırma anahtarı biçimiyle (`Bridge:Token`) yalnız testlerde: `JobEndpointsTests.cs:351,352`, `Support/BridgeFactory.cs:43` | köprü (telefon ile köprü arasındaki kimlik doğrulama belirteci) |
| `OPENAI_API_KEY` | **var** | yok | kaynak kodda **yok**; yalnız belge: `bridge/spike/F0-2.md:32`, `bridge/spike/F0-2b-PoC-A.md:26,114` | üçüncü taraf; bu depoda tüketen kod yok. Tüketici: bilinmiyor (depo dışı bir araç) |
| `STITCH_API_KEY` | **var** | yok | kaynak kodda **yok**; test: `ChildEnvironmentTests.cs:15,69`; belge: `bridge/README.md:233`, `bridge/spike/F0-2.md:32`, `bridge/spike/F0-2b-PoC-A.md:26,114` | üçüncü taraf; bu depoda tüketen kod yok. Tüketici: bilinmiyor (depo dışı bir araç) |

Sayılar: kalıcı kullanıcı ortamında 10 ad, desene uyan 3 (yukarıdakiler). Kalıcı makine ortamında 17 ad, desene uyan 0. Desene uymayan adlar listelenmedi. `mobile/` altında üç adın hiçbiri geçmiyor.

`ANTHROPIC_API_KEY`, `GH_TOKEN`, `GITHUB_TOKEN`: kalıcı kullanıcı ve makine ortamında **yok** (desene uyarlardı; listede çıkmadılar).

## Ölçülemedi ve ölçülmedi

- **Ölçülemedi: süreç ortamı (okuma 3).** Değer döndürmeyen bir çağrı yok. Var olan kayıt: PoC-A ölçüm belgesi (`bridge/spike/F0-2b-PoC-A.md`, ön koşul 3) bir Code oturumunun sürecinde desene uyan sekiz ad gördü. Bunların üçü yukarıdaki kalıcı adlardır; öteki beşi (`CLAUDE_CODE_MESSAGING_TOKEN`, `CLAUDE_CODE_SDK_HAS_HOST_AUTH_REFRESH`, `GIT_ASKPASS`, `USE_LOCAL_OAUTH`, `USE_STAGING_OAUTH`) bugünkü okumada kalıcı kullanıcı ve makine ortamında yok; yani o sürece uygulama tarafından verilmiş olmalılar (çıkarım; bu oturumda ölçülmedi).
- **Ölçülmedi (okunmadı; "yok" sayılmaz):** Windows Kimlik Bilgisi Yöneticisi; tarayıcı ve uygulama oturum depoları; `.ssh`; `gh` ve `git` kimlik yardımcıları; kullanıcı profilindeki yapılandırma dosyaları; Claude ve öteki araçların kendi oturum depoları. Kurucunun `gh` girişinin geniş kapsamı ayrı açık konudur (#16 yorum 7246469999).
- **Ölçülmedi: fiili miras.** Bir sürecin kalıcı kullanıcı ortamını varsayılan olarak miras alabileceği belgelenmiş davranıştır; köprünün, ajan koşusunun ya da başka bir sürecin fiilen ne aldığı bu envanterde ölçülmedi.
- **Okunmadı: tüketen kodun davranışı.** Tabloda yalnız adın geçtiği dosya ve satır var; o kodun adı nasıl kullandığı (örneğin alt sürece geçirip geçirmediği) bu işin kapsamında okunmadı. `ChildEnvironmentTests.cs` içinde adların geçmesi, F0-1'in alt süreç ortamı izin listesinin bu adları sınadığına işaret eder; doğrulaması bu belgenin konusu değil.

## Değişmeyenler

Ortam, kayıt defteri ve depo dışındaki hiçbir dosya değişmedi. Dış istek, ağ çağrısı, köprü, ajan ya da uygulayıcı oturumu yok. Yazılan tek dosya bu belgedir.

## Sonuç

Bulgu: kalıcı kullanıcı ortamında üç sır adı duruyor: köprü belirteci ve iki üçüncü taraf anahtarı. Kalıcı makine ortamında desene uyan ad yok. Üçüncü taraf anahtarlarını bu depodaki hiçbir kaynak kod tüketmiyor; köprü belirtecini yalnız köprü tüketiyor.

Sonraki kararın seçenekleri (karar değil; her biri ayrı plan ve ayrı kurucu yetkisi ister):

1. **İki üçüncü taraf anahtarı:** Founder OS'un ihtiyacı değil. Kalıcı ortamdan çıkarılması ya da yalnız onları kullanan aracın kendi deposuna taşınması; hangi aracın kullandığını kurucu bilir.
2. **Köprü belirteci:** kalıcı kullanıcı ortamı yerine yalnız köprü sürecine verilmesi (örneğin köprüyü başlatan komutta ya da korumalı bir kullanıcı sır deposunda) ve taşıma sırasında yenilenmesi.
3. **Ajan için ayrı düşük yetkili kimlik:** F0-2b'nin sanal makine yönüyle (K-040) birlikte tasarlanır; sanal makineye hiçbir kalıcı sır girmez.

Öncelik yüksek kalır (A54): gerçek ajan koşusundan önce en az 1 ve 2 çözülmüş olmalı.
