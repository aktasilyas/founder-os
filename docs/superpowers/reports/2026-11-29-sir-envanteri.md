# SIR-1: kalıcı ortamdaki sırların ad ve kapsam envanteri

Plan: `docs/superpowers/plans/2026-11-29-sir-envanteri-salt-okunur.md` (r2, blob `76be6475`). Issue: #90. Yetki: Y-023 (K-039). Yapan: mimar (CTO), kendi Code oturumunda, kurucunun o oturumdaki açık başlangıcıyla ("Evet, başla"; 29 Kasım 2026). Taban: `main` `03923ee`. Sürüm: r2 (denetçi `SIR-1/TESLIM` T1 CHALLENGE, PR #91 yorum 7260692177: üç çıkarım daraltıldı; yeni okuma yapılmadı).

Bu belge yalnız envanterdir. Hiçbir değer okunmadı, karşılaştırılmadı, uzunluğu ya da özeti alınmadı. Sırların ortamda bulunması sızıntı kanıtı değildir. Hesap adı, kullanıcı yolu ve adres yazılmadı. Makine okumalarının yapıldığı ve ortamın değişmediği, yapanın beyanıdır; bağımsız yinelenmedi.

## Okumalar ve kullanılan çağrılar

| # | Okuma | Çağrı | Değer döndürür mü |
|---|---|---|---|
| 1 | Kalıcı kullanıcı ortamı | `[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $false).GetValueNames()` | Hayır; yalnız ad dizisi. `GetValue` çağrılmadı; anahtar salt okunur açıldı |
| 2 | Kalıcı makine ortamı | `[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment', $false).GetValueNames()` | Hayır; aynı |
| 3 | Süreç ortamı (bu oturum) | **yapılmadı** | Windows'ta süreç ortamını okuyan çağrıların hepsi adlarla birlikte değerleri de döndürür; denetçinin T2 uygulama notu gereği kullanılmadı (aşağıda "Ölçülemedi") |
| 4 | Depo içi ad eşleşmesi | `git grep -n -o -I -F <ad> 03923ee -- bridge mobile` | Hayır; `-o` yalnız eşleşen adı basar, satır metnini basmaz. Sabit commit'in izlenen dosyaları; **yalnız `bridge/` ve `mobile/`**; bu iki dizinde izlenen sembolik bağ yok (0) |

Okuma 1 ve 2'de adlar betik içinde desenle süzüldü (token, key, secret, pass, cred, auth, proxy, oauth, api; büyük/küçük harf duyarsız); çıktıya yalnız desene uyan adlar ve sayılar alındı. Yönetici, kimlik ya da güvenlik istemi çıkmadı. Dur koşulu oluşmadı: desene uyan bütün adlar önceden kayıtlı (PoC-A ölçüm belgesi), yeni ya da bilinmeyen ad yok.

## Envanter

Son sütun **ad eşleşmesidir, tüketim kanıtı değildir:** eşleşen satırlar plan gereği okunmadı; bir dosyada adın geçmesi o kodun adı okuduğunu ya da nasıl kullandığını göstermez. Test ve belge eşleşmeleri üretim tüketicisi değildir.

| Ad | Kalıcı kullanıcı | Kalıcı makine | `bridge/` ve `mobile/` içinde adın geçtiği yer (dosya:satır) | Tüketici |
|---|---|---|---|---|
| `Bridge__Token` | **var** | yok | kaynak dizini: `bridge/src/FounderOs.Bridge/Api/BearerTokenMiddleware.cs:7`, `bridge/src/FounderOs.Bridge/Application/BridgeOptions.cs:58`; test: `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/ChildEnvironmentTests.cs:14,66`; belge: `bridge/README.md:10,16,30,133`, `bridge/spike/F0-2.md:32`, `bridge/spike/F0-2b-PoC-A.md:26,114`. Yapılandırma anahtarı biçimiyle (`Bridge:Token`) yalnız test dosyalarında: `JobEndpointsTests.cs:351,352`, `Support/BridgeFactory.cs:43` | **bu işte kanıtlanmadı.** Ad köprünün kaynak dizininde iki dosyada geçiyor; fiili okuma ve kullanım ölçülmedi. Öteki dizinlerdeki ve depo dışındaki tüketiciler: bilinmiyor |
| `OPENAI_API_KEY` | **var** | yok | kaynak dizininde eşleşme yok; yalnız belge: `bridge/spike/F0-2.md:32`, `bridge/spike/F0-2b-PoC-A.md:26,114` | bilinmiyor |
| `STITCH_API_KEY` | **var** | yok | kaynak dizininde eşleşme yok; test: `ChildEnvironmentTests.cs:15,69`; belge: `bridge/README.md:233`, `bridge/spike/F0-2.md:32`, `bridge/spike/F0-2b-PoC-A.md:26,114` | bilinmiyor |

Sayılar: kalıcı kullanıcı ortamında 10 ad, desene uyan 3 (yukarıdakiler). Kalıcı makine ortamında 17 ad, desene uyan 0. Desene uymayan adlar listelenmedi. `mobile/` altında üç adın hiçbiri geçmiyor.

`ANTHROPIC_API_KEY`, `GH_TOKEN`, `GITHUB_TOKEN`: kalıcı kullanıcı ve makine ortamında **yok** (desene uyarlardı; listede çıkmadılar).

## Ölçülemedi ve ölçülmedi

- **Ölçülemedi: süreç ortamı (okuma 3).** Değer döndürmeyen bir çağrı yok. Var olan kayıt: PoC-A ölçüm belgesi (`bridge/spike/F0-2b-PoC-A.md`, ön koşul 3) bir Code oturumunun sürecinde desene uyan sekiz ad gördü. Üçü yukarıdaki kalıcı adlardır. Öteki beşi (`CLAUDE_CODE_MESSAGING_TOKEN`, `CLAUDE_CODE_SDK_HAS_HOST_AUTH_REFRESH`, `GIT_ASKPASS`, `USE_LOCAL_OAUTH`, `USE_STAGING_OAUTH`) için bilinen yalnız şudur: PoC-A'da o sürecin ortamında vardılar; bugünkü kalıcı kullanıcı ve makine kayıtlarında yoklar. **Kaynakları bilinmiyor**; uygulamanın, başlatıcının ya da oturumun vermiş olması yalnız olasılıktır.
- **Ölçülmedi: depo aramasının dışı.** Arama yalnız `bridge/` ve `mobile/` dizinlerindedir; deponun öteki dizinleri (`src/`, `docs/`, kök dosyalar, `.claude/`, `.github/`) ve depo dışındaki araçlar aranmadı.
- **Ölçülmedi (okunmadı; "yok" sayılmaz):** Windows Kimlik Bilgisi Yöneticisi; tarayıcı ve uygulama oturum depoları; `.ssh`; `gh` ve `git` kimlik yardımcıları; kullanıcı profilindeki yapılandırma dosyaları; Claude ve öteki araçların kendi oturum depoları. Kurucunun `gh` girişinin geniş kapsamı ayrı açık konudur (#16 yorum 7246469999).
- **Ölçülmedi: fiili miras.** Bir sürecin kalıcı kullanıcı ortamını varsayılan olarak miras alabileceği belgelenmiş davranıştır; köprünün, ajan koşusunun ya da başka bir sürecin fiilen ne aldığı ölçülmedi.

## Değişmeyenler

Ortam, kayıt defteri ve depo dışındaki hiçbir dosya değişmedi. Dış istek, ağ çağrısı, köprü, ajan ya da uygulayıcı oturumu yok. Yazılan tek dosya bu belgedir.

## Sonuç

**Bulgu (kanıtlanan):** kalıcı kullanıcı ortamında desene uyan üç ad var: `Bridge__Token`, `OPENAI_API_KEY`, `STITCH_API_KEY`. Kalıcı makine ortamında desene uyan ad yok. `bridge/` ve `mobile/` içinde `Bridge__Token` adı köprünün kaynak dizininde iki dosyada geçiyor; öteki iki ad kaynak dizininde geçmiyor.

**Kanıtlanmayan:** bu adları fiilen kimin tükettiği; iki üçüncü taraf anahtarının Founder OS için gerekli olup olmadığı; kaldırılabilir olup olmadıkları.

**Sonraki adım için hipotezler** (karar ve öneri değil; hiçbir değer okuma, silme, taşıma, iptal ya da yenileme bu işte yok; her biri ayrı plan ve ayrı kurucu yetkisi ister):

1. Önce tüketici sahipliği: kurucu iki üçüncü taraf anahtarını hangi aracın kullandığını söyler ya da "bilmiyorum" der. Sahip belirlenmeden kaldırma ya da taşıma önerilmez.
2. Hipotez: köprü belirteci kalıcı kullanıcı ortamı yerine yalnız köprü sürecine verilebilir ve taşınırken yenilenebilir. Önce köprünün belirteci fiilen nereden okuduğu kod okunarak doğrulanmalı (ayrı küçük iş).
3. Ajan için ayrı düşük yetkili kimlik, F0-2b'nin sanal makine yönüyle (K-040) birlikte tasarlanır.

Öncelik yüksek kalır (A54): gerçek ajan koşusundan önce sır konusu çözülmüş olmalı.
