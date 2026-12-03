# GP-04: kapı (anahtarsız dilim): rapor

Issue #265. Plan issue gövdesindedir (Y-033 (1); denetçi sınırları 7357393496). Yetki: Y-033 ve Y-011. Dal `is/265-gp-04-kapi`, `origin/main@faf74f7`'den açıldı. Çalışma sırasında `main` `70e6969`'a ilerledi (PR #241, yalnız `MIMAR-DEVIR.md` ve `ROADMAP.md`; kapsamla kesişmiyor, mimar kaydı). Yazan: Claude Code uygulayıcı oturumu `fos-is-265` (yerel worktree). Oturum bağlam dolunca otomatik devirle yenilendi; aynı yürütücü zinciridir, ikinci bir yazan yoktur.

## Durum

Sürüyor: düzeltme turu 1 (mimar yorumu 7372375561 ve eki 7372495755; denetçi CHALLENGE 7372225434 ve görüşü 7372425661) uygulandı, kanıt bekleniyor. Kanıt yalnız PR #275'in güncel uçtaki `ci` koşusudur. Bu turda yerel test ve yerel API koşusu yapılmadı (Y-033 (2)); yalnız dosyaların Python ve JSON sözdizimi ayrıştırıldı. "Daldan kuru koşu" kabulü değişti: kanıt koşucudaki fixture testleri ve birleşmeden sonra `main`'den ilk kuru koşudur (mimar yanıtı 1).

## Kaldığı yer

- Son biten: düzeltme turu 1'in üç maddesi, beş yanıtın gereği (commit `795260e`) ve ekin madde 1'i (koşunun checkout SHA'sı; ayrı commit); dal güncel `main` (`70e6969`) ucunu içeriyor, birleştirme gerekmedi; push.
- Sıradaki: PR #275'in yeni uçtaki `ci` koşusu; sonuç (HEAD, taban, koşu bağlantısı, eklenen fixture adları) issue #265'e. Kırmızıysa aynı turda düzeltilir.
- Yarım iş: yok.

## Yapılan

| Dosya | Ne |
|---|---|
| `.github/kapi/yollar.yml` | Ek A desen listesi (R0–R3, `testler`, `altin`, `uretilmis`). Uygulayıcı değiştirmedi; bulgular aşağıda |
| `.github/kapi/ayar.json` | Kapı ayarı. GP-01 ve GP-05 çıktıları (`makine_kullanicisi`, `kontrol_issue`, `kapi_uygulama_kimligi`) `null`; null girdi kapalı-hatadır |
| `.github/kapi/kapi.py` | Bağımlılıksız karar betiği. Komutlar: `hukum`, `nobet`, `yollar-denetimi`, `denetim-yaz`. API'den yalnız GET (`denetim-yaz` hariç); PR kodunu çekmez, çalıştırmaz; PR başlığı, dal adı ve gövde yalnız veridir ve çıktıya `guvenli()` ile yazılır |
| `.github/kapi/fixtures/{temel,senaryolar,nobet}.json`, `.github/kapi/test_kapi.py` | 78 hüküm senaryosu, nöbet senaryoları, harita ve girdi testleri, CODEOWNERS testi |
| `.github/workflows/kapi.yml` | Tetik yalnız `workflow_run` (`ci`, `completed`) ve `workflow_dispatch`. `ref-denetimi` (ref `main` değilse ya da SHA `main`'in ucu değilse kırmızı), `kapi-kuru` (anahtarsız hüküm, özete yazar), `kapi-hukum` (anahtarlı; bu dilimde `if: ${{ false }}`) |
| `.github/workflows/nobet.yml` | Yalnız `workflow_dispatch` (düzeltme turu 1, yanıt 5), `contents: read`, yalnız bilgi yazar; etiket koymaz. `durt.yml` bu PR'dan çıkarıldı (Karar 3) |
| `.github/CODEOWNERS` | Her R3 deseni tek satır, sahibi yalnız kurucu. Desenler `yollar.yml` ile birebir (test) |
| `.github/ci/bekci.py` | Yalnız `.github/workflows/kapi.yml` adına bağlı K1, K6, K7 daralması ve KP1–KP8. `--ad <ad> <dosya>` fixture kipi |
| `.github/ci/fixtures/bekci-kapi-mutasyonlari.json`, `.github/ci/test_bekci.py` | Negatifler: gerçek `kapi.yml`'e tek tek uygulanan 23 değişiklik ve `ci.yml`'e 3 değişiklik |
| `.github/workflows/ci.yml` | Yalnız `ci-kopru`'ya "Kapı fixture testleri" adımı: iki `unittest discover` ve `kapi.py yollar-denetimi` (bilgi) |

### Kabul (B) maddelerinin karşılığı

- **Fixture testleri** (`senaryolar.json`): dört sınıf (`r0-belge`, `r1-temel`, `r2-yol-*`, `r3-*`); yeniden adlandırma (`yeniden-adlandirma-r3-ten-cikis`, `-r3-e-giris`); sayfalama (`sayfalama`, üç sayfa okunduğu ayrıca sınanır); her derinlikte talimat dosyası adları; karışık sınıflı R3; yalnız taşıma; kabuk özel karakterli başlık ve dal (normal hüküm; `subprocess` ve `os.system` testte yasaklanır, çıktıda `$(`, ters tırnak, `::error` yok); test zayıflatma (`test-silinen-satir`, `test-skip-dart`, `test-skip-csharp`, `test-sayisi-duser`, `test-derleme-ozniteligi`: R2); `taban-dusurme` ve `taban-ortam-silme` (R3).
- **Fark 3 (f) hazırlığı:** `sahte-ci-ve-kapi-denetimi`, `kosuyu-baska-uygulama-yazdi`, `ci-adli-baska-is-akisi`: başka kimliğin yazdığı `kapi`/`ci` denetimi kanıt sayılmaz; `test_sahte_denetimler_hic_okunmaz` check-run uç noktasının hükümde hiç okunmadığını gösterir.
- **Karar 3:** `test_karar_3_eski_hukme_dayanmaz`: aynı HEAD'de onay geri çekilince ve DUR konunca yeniden sorgu kırmızı verir.
- **Karar 4:** yeşil hüküm HEAD, `main`, birleşim SHA'sı ve ebeveynleri, iş akışı kimliği ve yolu, koşu kimliği ve denemesi, altı işin sonucu ve koşuyu yazan uygulamayı taşır (test). `main-hareket-etti`, `eski-yesilin-yeniden-oynatilmasi`, `r3-onay-geri-cekildi`, `issue-govdesi-ve-etiket-goruntusu-veri`, `taslak-pr`: kırmızı. Olayın taban alanı kaynak alınmaz; her koşu PR, HEAD, `main`, aktör ve DUR'u yeniden sorgular.
- **Ek kabuller:** `sinif-cakismasinda-yuksek`, `bilinmeyen-yol` (R2); test tabanı `main`'deki `taban.json`'dan okunur.
- **Denetçi negatifleri** (`bekci-kapi-mutasyonlari.json`, her biri `bekci.py`'yi kırmızı yapar): PR ref'i ya da PR deposunu çeken `checkout` (KP4); `persist-credentials: true` ve `ref: main` (KP4); PR'dan yerel eylem, artifact indirme, önbellek (KP5); dal adı, başlık, gövde (commit mesajı) ve dispatch girdisinin `run:` satırına ya da gövdesine gömülmesi (KP7); yanlış ve eksik `environment`, ortamsız işte sır (KP6); başka sır ve işler dışında (üst düzey `env:`) sır (K6); `main` dışı ref ve `ref-denetimi`'ne bağlı olmayan iş (KP8); `pull_request_target` (K1), `pull_request` tetiği ve başka iş akışını dinleme (KP1); yazma izni ve iş düzeyi izin (K7). Test her değişikliğin yorum değil kod satırını değiştirdiğini de denetler.
- **K1–K7 `ci.yml`'de aynen:** gerçek `ci.yml` yeşil; `workflow_run`, sır ve `pull-requests: read` eklenince K1, K6, K7 kırmızı. Aynı `kapi.yml` başka adla (`ci.yml`, `kapi2.yml`, `nobet.yml`) K1, K6 ve K7'ye takılır: istisna yalnız bu dosya adına bağlıdır.
- **Uyarı (denetçi sınırı):** dosya adına bağlı istisna güvenlik sınırı değildir ve `bekci.py` tek başına güvenlik kanıtı sayılmaz. Sözdizimsel, satır temelli bir denetimdir. Asıl sınır anahtarın yalnız `main`'e açık `kapi` ortamında durması ve `main` kural kümesidir (GP-01, GP-05).

### Fark 5: izinler

**`kapi.yml` `GITHUB_TOKEN`** (her biri salt okunur; iş düzeyinde izin yok):

| İzin | Gerekçe |
|---|---|
| `actions: read` | `ci` iş akışını, koşusunu ve işlerini okumak |
| `checks: read` | koşuyu yazan uygulamayı (check suite) okumak |
| `contents: read` | `main` ref'i, ağaç, birleşim commit'i, `taban.json`, depoyu çekmek |
| `issues: read` | zaman çizelgesi (etiket olayları, DUR, tuzak teli) |
| `pull-requests: read` | PR, değişen dosyalar, incelemeler |

**Kapı Uygulaması belirteci** (GP-01, #267 C; bu işte kullanılmıyor): yalnız **Checks: write** (`kapi` denetimini yazmak). Okumayı `GITHUB_TOKEN` yapar; bu yüzden uygulamaya **Pull requests: read** ve **Contents: read** gerekmez. Uygulama kurulumu GitHub'da Metadata: read'i zorunlu getirir. İş akışı belirteci `permission-checks: write` ile yalnız bu izne indirir. Fazla izin istenmedi. Hedefteki "Pull requests ve Contents okuma" ancak okuma da uygulama belirteciyle yapılacaksa gerekir (Mimara sorular 4).

## Düzeltme turu 1 (mimar 7372375561)

1. **`ci` koşusunun sınanan birleşime bağlanması.** Zaman karşılaştırması (`ci-eski`, `ana_ulasma`) kaldırıldı. Koşu kaydı sınadığı birleşim SHA'sını taşımadığı için bağ içerikten kurulur (`birlesim_bagi`): HEAD güncel `main` ucunu içermeli (`compare/{main}...{HEAD}` `behind_by` 0; değilse `head-main-gerisinde`) ve güncel birleşim commit'inin ağaç SHA'sı HEAD'in ağaç SHA'sına eşit olmalı (değilse `birlesim-agaci-farkli`). Okunamayan alan kapalı-hatadır. **Varsayımlar:** `main` yalnız ileri gider (zorla itme yok; GP-05 kural kümesi); PR'ın hedef dalı değişmez (`pr-taban-dali` ayrıca denetlenir). Bu ikisi tutunca HEAD'e ait her `pull_request` koşusu aynı ağacı sınamıştır. **Bedel:** `main` her hareket ettiğinde dal güncellenir, HEAD değişir ve R2/R3 onayı yenilenir. `main` ucunun push koşusunun yeşil olması (`main-kirmizi`, yoksa `main-ci-yok`) korunur. Fixture'lar: `dogru-head-yeni-zaman-baska-birlesim` (denetçinin adıyla), `head-main-gerisinde`, `birlesim-agaci-farkli`, `compare-okunamadi`, `birlesim-agaci-yok`; `eski-yesilin-yeniden-oynatilmasi` artık zamandan bağımsız `head-main-gerisinde` ile kırmızı; `main-zamani-kaydi-yok` → `main-kosusu-yok`.
2. **Yazmadan önce yeniden doğrulama.** `denetim-yaz` artık `denetim_govdesi` ile hükmü yazmadan hemen önce yeniden hesaplar (HEAD, `main`, birleşim, onay, DUR, PR durumu). Dosyadaki hüküm yeşil değilse, yeniden hesaplanan yeşil değilse ya da `head_sha`, `ana_sha`, `birlesim_sha`, `birlesim_ebeveynleri`, `birlesim_agaci`, `kosu_kimligi`, `kosu_denemesi` alanlarından biri eksik ya da farklıysa `failure` yazar (`yeniden-dogrulama`). Okuma `GITHUB_TOKEN`, yazma Kapı Uygulaması belirteciyle yapılır. Anahtarlı iş kapalı kalır (`if: false`). Testler (`DenetimYaz`): HEAD değişti, `main` değişti, birleşim değişti, onay geri çekildi, DUR kondu, PR kapandı, bağlam alanı eksik, dosyadaki hüküm kırmızı → hiçbiri `success` yazmaz; değişmeyen yeşil → `success`.
3. **Test tabanının kalıcılığı (yalnız saptama).** `sayim.py` artık `sayim-ozet` başlıklı bir not yazar (`{ortam: geçen}` JSON'u). `kapi.py` (`taban_kaliciligi`) `main` ucunun yeşil push koşusundaki `sayim` işinin notunu okur ve `main`'deki `taban.json` bu sayımın gerisindeyse `taban-geride`, not ya da ortam yoksa `taban-sayim-yok` (kapalı-hata) verir. PR'ın kendi sayımı okunmaz. Harita, sınıf anlamı ve `taban.json` değişmedi; tabanı kimin, hangi sınıfla yükselteceği ayrı karardır. Fixture'lar: `taban-geride`, `taban-sayim-yok`, `taban-sayim-ortam-eksik`, `taban-sayim-baska-baslik`, `pr-kendi-sayimi-kaynak-degil`. Okunan tek check-run uç noktası bu nottur (`test_sahte_denetimler_hic_okunmaz` buna göre daraltıldı: commit'e yazılmış `kapi`/`ci` denetimleri hâlâ hiç okunmaz).
   - **Sıra (#230 ile):** not, bu PR birleştikten sonraki ilk `main` push koşusunda yazılır. O ana dek her hüküm `taban-sayim-yok` ile kırmızıdır (kapı zaten canlı değil). #230 birleşirse mobil sayım (rapora göre yaklaşık 2.455) taban 2.353'ü aşar ve bütün PR'lar `taban-geride` ile kırmızı olur; ilk iş taban yükseltme PR'ıdır (bugün R3, kurucu onayı). #230 bu PR'dan önce birleşirse aynı durum bu PR birleşince ortaya çıkar.

**Beş yanıtın gereği:** (1) kuru koşu tablosu "kanıt değil" başlığına alındı, tekrarlanmadı; (2) #268'den taşınan iki iş bu PR'a girmedi (GP-10); (3) harita değişmedi; (4) uygulama ayarına dokunulmadı; (5) `nobet.yml`'den `schedule` kaldırıldı, `durt.yml` PR'dan çıkarıldı.

## Düzeltme turu 1 eki (mimar 7372495755)

1. **Koşunun gerçek checkout SHA'sı (madde 1 sıkılaştı).** Kaynak, mimarın aday kaynağıdır ve belgeden doğrulandı (deney yapılmadı):
   - İş akışı söz dizimi: `run-name` ifadeleri `github` ve `inputs` bağlamlarına başvurabilir; `run-name` yoksa ad olaya özgüdür (`pull_request` için PR başlığı).
   - Olaylar sayfası, `pull_request`: `GITHUB_SHA` "Last merge commit on the `GITHUB_REF` branch", `GITHUB_REF` `refs/pull/N/merge`.
   - Yeniden koşma: koşu özgün olayın aynı `GITHUB_SHA` ve `GITHUB_REF` değerini kullanır.
   - REST açıklaması (`github/rest-api-description`, `workflow-run` şeması): `display_title` için "The event-specific title associated with the run or the run-name if set, or the value of `run-name` if it is set in the workflow." Alan zorunludur.
   
   Uygulama: `ci.yml`'e `run-name: ci ${{ github.sha }}` eklendi. `kapi.py` seçilen `pull_request` koşusunun `display_title` alanını `ci <40 hane>` biçimine **tam eşleşmeyle** okur ve güncel `merge_commit_sha` ile birebir karşılaştırır. Alan yok ya da biçim tutmuyor → `ci-checkout-yok` (kapalı-hata); başka SHA → `ci-checkout-farkli`. Zaman kullanılmaz. Ata (`head-main-gerisinde`) ve ağaç (`birlesim-agaci-farkli`) denetimleri gerekli koşul olarak sürer. `kosu_checkout_sha`, `denetim-yaz`'ın yeniden doğruladığı alanlara eklendi.
   - Fixture'lar: `ci-checkout-alani-yok`, `ci-checkout-bicim-bozuk` (PR başlığı), `ci-checkout-ek-metin`, `ci-checkout-baska-sha`. `eski-yesilin-yeniden-oynatilmasi` ve `dogru-head-yeni-zaman-baska-birlesim` artık eski birleşim SHA'sını taşır ve ayrıca `ci-checkout-farkli` bekler. Temel fixture'daki koşular `display_title` taşır.
   - **Varsayım (PR verisiyle etkilenme):** `pull_request` koşusu birleşim commit'i bağlamında çalışır; iş akışı dosyasının da birleşim commit'inden okunduğu belgede açık cümleyle yazmıyor, `pull_request_target` karşıtlığından çıkarımdır. Bu doğruysa `run-name` ifadesini PR değiştirebilir; ama `ci.yml` R3'tür ve kurucunun güncel HEAD onayını ister. `github.sha` değerini PR seçemez; PR başlığı alana yalnız `run-name` kaldırılırsa girer ve o zaman tam eşleşme tutmaz. Mimara sorular 6.
   - **Bedel:** bu ekten önceki bütün koşuların (bu PR'ın önceki koşuları dahil) `display_title`'ı PR başlığıdır; yeniden koşturmak alanı değiştirmez. Açık PR'lar kapıdan yeşil almak için yeni bir olay (itme ya da dal güncellemesi) ister. `main` push koşuları da birleşmeden sonra `ci <sha>` adını taşır.
   - Hedef değişimi ve eski birleşimin yeniden oynatılması GP-06'nın canlı testidir.
2. **Madde 3:** yön (c) kayda alındı; bu turda yalnız saptama kuralı ve fixture'ı var (yukarıda), genişletilmedi.
3. **Kayıt (GP-06 negatifi, bu turun dışında):** `sayim.py`'de yinelenen `testDone` sayacı iki kez artırabilir; yinelenen test kimliği, eksik ve sahte rapor negatifleri GP-06'ya.

## Plandan sapmalar

1. **Yerel Python koşusu.** Y-033 (2) "test yalnız GitHub koşucusunda" diyor. Yerelde `python -m unittest` ve `bekci.py` geliştirme sırasında koşuldu; kanıt sayılmaz. Kanıt PR'ın `ci` koşusudur.
2. **Kuru koşu yerelde, salt okunur.** `kapi.yml` henüz `main`'de olmadığından koşamaz (Mimara sorular 1). Bunun yerine daldaki `kapi.karar` yerelde, `gh api` üzerinden yalnız GET ile gerçek PR'lara koşuldu (geçici betik, repoya girmedi; belirteç görülmedi, `gh` CLI'nin kendi oturumu). Sonuçlar aşağıda.
3. **`create-github-app-token` girdisi:** `v3.4.0` (`f418cff3`, etiket commit'i doğrulandı) `app-id`'yi kullanımdan kalkmış sayıyor, yerine `client-id`'yi öneriyor. İş `if: false` olduğu için hiç koşmaz; açılacağı R3 PR'ında GP-01'in verdiği kimliğe göre seçilmeli.

## Kanıt değil: yerel salt okunur API koşusu (ilk tur, `main@70e6969`)

Mimar yanıtı 1 gereği bu tablo kanıt sayılmaz ve koşu tekrarlanmadı.

| PR | Hüküm | Nedenler |
|---|---|---|
| #230 | kırmızı (R2) | `boyut-bol` 631 satır, `onay-kurucu-yazar`, `onay-yok`, `dur-okunamadi` (Kontrol issue'su tanımsız). `ci` doğrulaması geçti: koşu 47061683139 (07:53Z) `70e6969`'un `main`'e girişinden (07:48Z) sonra; altı işin altısı yeşil |
| #234 | kırmızı (R0) | `pr-taslak`, `birlesim-eski`, `ci-kosu-yok`, `dur-okunamadi` |
| #268 (birleşmiş) | kırmızı (R3) | `pr-kapali`, `birlesim-*`, `ci-eski`, `onay-*`, `dur-okunamadi` |
| #99 | kırmızı (R3) | `birlesim-yok`, `ci-kosu-yok`, `onay-*`, `dur-okunamadi` |

Hepsi beklenen hüküm. `ayar.json`'daki null alanlar yüzünden bugün hiçbir PR yeşil olamaz (`dur-okunamadi` kapalı-hata). Bu tasarım gereğidir. Kendi PR'ımdaki koşu, `ci` bitince issue'ya yazılacak.

## Yol haritası denetimi (güncel ağaç `70e6969`, 1.186 dosya)

Dağılım: R0 259, R1 406, R2 235, R3 286; 72 dosya listelenmemiş (R2). Haritayı değiştirmedim; mimara:

- **Hiçbir dosyayla eşleşmeyen R3 desenleri (11):** `**/CLAUDE*.md`, `**/.codex/**`, `**/.mcp.json`, `**/.claude.json`, `.gitmodules`, `.husky/**`, `.ripgreprc`, `docs/yonetim/**`, `docs/advisory/**`, `**/Directory.Packages.props`, `**/dart_test.yaml`. Gelecekteki dosyaları korudukları için zararsız.
- **Erişilemeyen R1 desenleri (3):** `bridge/src/**/Domain/**`, `bridge/src/**/Api/{Digest,Goal,Job,Project}Endpoints.cs`, `bridge/src/**/Api/ServerSentEvents.cs`. R2 `bridge/src/**` hepsini kapsıyor ve yüksek sınıf geçerli olduğu için bu yollar hiçbir zaman R1 olamaz. Ek A'nın niyeti R1 ise harita düzeltmesi gerekir. Bu R3 bir değişikliktir.
- **İki sınıfa düşen:** `docs/**` (R0) ile beş yönetim dosyası (R3); `bridge/tests/**` (R1) ile `*.csproj`, `Fixtures/**`, `restore-preflight.sh`, `WindowsFactAttribute.cs`; `mobile/lib/**` (R1) ile R2 alt yolları; `bridge/templates/**` (R2) ile `**/AGENTS*.md` ve `**/.gitattributes` (R3). Hepsinde yüksek sınıfın geçmesi niyetle tutarlı görünüyor.

## Sorunlar

- Çözülen: `test_kapi.py`'de `kur()` senaryo yanıtını kopyalamadan veriyordu. `test_karar_3` paylaşılan fixture'a inceleme ekleyince `r3-onayli` sonraki testte kırmızı dönüyordu (`onay-yok`). `copy.deepcopy` ile düzeltildi.
- Çözülen: hüküm özetinde neden kodları ters tırnak içindeydi; kabuk karakteri testi tüm özette ters tırnak arıyor. Kodlar düz yazıldı.
- Çözülen: `kapi.yml` için genel K6 kapalıydı ve `kapi_denetle` sırrı yalnız `jobs:` altında arıyordu. Üst düzey `env:`'de başka bir sır geçebiliyordu. İşler dışındaki her sır artık K6; negatifi `ust-duzey-env-sir`.
- Önceki oturumda bir `Write` çağrısı hata verdi (negatif fixture dosyası). Bu oturumda yeniden yazıldı.

## Açık riskler

- **`nobet` izinleri:** `contents: read` ile özel depoda `commits/{sha}/pulls`, check-run'lar ve issue zaman çizelgesi okunamayabilir. Bugün `kapi_uygulama_kimligi` null olduğundan nöbet her koşuda "DUR-1 istenir (kapalı-hata)" yazar. Yalnız bilgi yazar, etiket koymaz; K7 genişletilmedi.
- **Actions dakikası:** `nobet` artık yalnız elle koşar (zamanlı koşu ayda ~720 dakika harcardı). `kapi` her `ci` tamamlanmasında `ref-denetimi` ve `kapi-kuru` için iki kısa iş ekler (özel depoda iş başına en az 1 dakika faturalanır); birleşmeden önce koşmaz. `durt` yok.
- **`nobet` dispatch ref'i:** elle dispatch başka dal seçebilir; iş `contents: read` ile yalnız bilgi yazdığı için etkisi yoktur. Zamanlı koşu açılırken `main` denetimi eklenmeli.
- `CODEOWNERS`: GitHub ayrıştırıcısı dalda hata bildirmiyor (`codeowners/errors` boş). Yalnız kural kümesinde "kod sahibi incelemesi" açılınca etkilidir (GP-05).
- `kapi.yml` ve `nobet.yml` birleşmeden koşamaz. İlk gerçek koşuları birleşmeden sonra (`nobet` için ilk elle dispatch, `kapi` için ilk `ci` tamamlanması) görülecek.

## Ertelenen bulgular

- GitHub PR dosya listesi en çok 3.000 dosya döndürür; `kapi.py` sayfa sınırını (30 × 100) aşınca ve `changed_files` ile liste tutmayınca kapalı-hata verir (`dosya-listesi-eksik`). Çok büyük PR bu yüzden hep kırmızıdır.

## İlyas'tan beklenen

- Birleştirme (yalnız kurucu, Y-033 (4)); öncesinde denetçi incelemesi (kritik kapı).

## Mimara sorular

1. **"Daldan anahtarsız kuru koşu" kabulü.** GitHub belgesine göre `workflow_run` ve `workflow_dispatch` olayları iş akışı dosyası varsayılan dalda olmadıkça tetiklenmez. Ayrıca `ref-denetimi` `main` dışı ref'i kasıtla kırmızı yapar. Bu yüzden `kapi.yml` birleşmeden daldan koşamaz; tetik eklemek denetçi sınırlarını bozar. Yerine `kapi.karar` daldan, yerelde, salt okunur gerçek API ile koşuldu (yukarıda). Bu maddenin kanıtı olarak yeterli mi, yoksa birleşme sonrası ilk `main` koşusu mu beklenmeli?
2. **#268'den taşınan iki küçük iş** (yorum 2 Aralık 20:37, NDK/CMake yorum cümlesi ve `ci-mobil-apk` özetindeki "Taban SHA" notu) onaylı gövdede yok. Yapmadım. Gövdeye girerse ayrı commit'le yaparım.
3. **Harita bulguları:** erişilemeyen üç R1 deseni düzeltilecek mi (ayrı R3 PR'ı)?
4. **Kapı Uygulaması izinleri:** okuma `GITHUB_TOKEN` ile yapıldığı için uygulamaya yalnız Checks: write yeterli. #267 C'deki izin listesi buna göre daraltılsın mı?
5. **`nobet` sıklığı:** saatlik koşu dakika bütçesinin yaklaşık üçte birini harcıyor ve bugün her koşu kapalı-hata yazıyor. GP-01 ayarları gelene dek `schedule` kapalı tutulup yalnız `workflow_dispatch` mı kalsın?

Yanıtlandı (mimar 7372375561): 1–5. Açık:

6. **`run-name` kaynağının PR'dan etkilenmesi.** `pull_request` koşusunda `run-name` ifadesi birleşim commit'indeki `ci.yml`'den gelir (belgede çıkarım; bkz. Düzeltme turu 1 eki). `ci.yml` R3 olduğu için bu yolu yalnız kurucu onaylı bir PR değiştirebilir. Bu, "alan PR verisiyle etkilenebiliyorsa kullanılmaz" şartını karşılıyor mu? Karşılamıyorsa bir ek: birleşim commit'indeki `ci.yml` blob'u `main`'dekiyle aynı değilse `ci-checkout-yok` (R3 PR'ları ilk koşuda kırmızı, birleşmeden sonra düzelir).
