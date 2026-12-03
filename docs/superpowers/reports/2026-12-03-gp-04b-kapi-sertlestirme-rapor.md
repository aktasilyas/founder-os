# GP-04b: kapı sertleştirme — rapor

Issue #276 (plan: issue gövdesi; yetki Y-033 (1)–(2), kurucu kararı "GP-04 yoluyla", 3 Aralık 2026, mimar kaydı 7373978408). Dal `is/276-gp-04b-kapi-sertlestirme`, taban `4ddd344482c21bad1e2a4f8961c4901080996d84` (`origin/main`, başlatma anı; sürdürmede yeniden doğrulandı). Taslak PR #277. Yazan: Claude Code uygulayıcı oturumu `fos-is-276` (yerel worktree). Derleme ve test yalnız GitHub koşucusunda; yerelde hiçbir test ya da betik koşturulmadı.

## Durum

Bitti (düzeltme turu 1 dahil) — denetçinin aynı HEAD ACCEPT'ini ve İlyas'ın kabulünü bekliyor. PR #277 taslak. Teslim kanıtı, bu rapor commit'inden sonra PR HEAD'i için güncel `main` birleşiminde koşan tam `ci` koşusudur (altı iş, `display_title` = birleşim SHA'sı); bağlantısı ve SHA'ları issue #276'daki son `[Uygulayan]` yorumundadır. İlk teslim HEAD'i `bcbbbf5`'in koşusu (47083605754) altı iş yeşildi. Ardından denetçinin aynı HEAD ACCEPT'i ve kurucu birleştirmesi (Y-033 (4)); birleşmeden sonra `main`'den anahtarsız kuru koşu (dispatch) kurucu/CTO işidir.

## Kaldığı yer

- Oturum iki kez bağlam devri eşiğinde durdu (mimar kaydı 7374466745). Bağlam temizlenen yeni turda commit'lenmemiş fark incelendi, kapılar yeniden denetlendi (`origin/main` hâlâ `4ddd344`), fark iki commit'e bölünerek itildi, eksik negatifler yazıldı.
- Commit'ler: `ba82561` (kapi.py, sayim.py, kapi fixture'ları), `b88edeb` (bekci.py), `06289f8` (bekci ve sayim negatifleri, test_bekci.py), `690d527` (rapor), `55fc255` (test_bekci.py sözdizimi düzeltmesi), `bcbbbf5` (rapor; ilk teslim). Düzeltme turu 1 (mimar 7375347886 ve 7375482644; denetçi `GP-04b/TESLIM/T1` CHALLENGE) ayrı commit'lerde, aşağıdaki "Düzeltme turu 1" bölümünde.
- Sıradaki: denetçi incelemesi; kurucu birleştirmesi; birleşmeden sonra `main`'den anahtarsız kuru koşu. Yarım iş: yok.

## Yapılan (madde madde)

**A. `bekci.py` (kapi.yml denetimi, kapalı-hata)**

1. **B1** — kapi.yml artık satır girintisiyle değil, dar bir YAML alt kümesiyle ağaca okunur (`Ayristirici`). Adım dizisi `steps:` ile aynı girintide de olsa okunur. Negatif: `test_kapi_mutasyonlari_esit_girintide` bütün kapi.yml mutasyonlarını (75: GP-04'ün 23'ü ve bu işin 52'si) adım dizisi eşit girintiye çekilmiş kapi.yml'de yeniden koşturur ve aynı kuralı bekler; `test_esit_girintili_adimlar_yesil` eşit girintili gerçek dosyanın yeşil kaldığını (KP9 değil) gösterir.
2. **B2** — checkout girdileri (`ref`, `persist-credentials`, `repository`, `token`, `ssh-key`) yalnız adımın `with:` eşlemesinden okunur; `uses:`/`run:` yalnız adım anahtarı düzeyinden. Negatifler: `b2-env-persist-ortuyor`, `b2-env-ref-ortuyor`, `b2-adim-duzeyinde-girdi`, `ikinci-checkout-env-ortuyor` (KP4).
3. **KP9 tanınmayan yapı** — akış stili eşleme (adım, iş, `with:`), tırnaklı ve boşluklu anahtar, anchor, alias, birleştirme anahtarı, etiket, kaçışlı çift tırnak, katlanmış blok, çok satırlı düz değer, sekme, belge ayırıcı, yinelenen anahtar, izin listesinde olmayan üst düzey/iş/adım anahtarı kırmızı. Yalnız düz öğeli akış dizisi (`[a, b]`) okunur. 19 negatif (`kp9-*`).
4. **KP8/KP6** — `ref-denetimi` işinin silinmesi, gövdesinin boşaltılması, kırmızı çıkışının silinmesi, ref adımının kimliği/koşulu, işin koşulu; öteki işlerde `if:` (yalnız `kapi-hukum`'da tam `${{ false }}`), `always()`, `!cancelled()`, `needs`'ten çıkma; `kapi-hukum` dışındaki işte `environment: kapi` kırmızı. 13 negatif.
5. **Eksik negatifler** — KP1 `types` değişimi (3), KP3 listede olmayan izin (2, K7 değil KP3), KP4 `token`, `ssh-key`, listede olmayan girdi; ikinci checkout'un (kapi-hukum) her girdisi: PR SHA'sı, `main` adı, ref silinmiş, persist true, persist silinmiş, `repository`, `token`, `ssh-key`, env örtmesi (9). İkinci checkout mutasyonlarının `eski` metni kapi-hukum'a özgü `permission-checks: write` satırıyla başlar (`uygula()` ilk geçişi değiştirdiği için).
- Ayrıca: `nobet.yml` gerçek metninin yeşil kaldığı test edildi (`test_gercek_nobet_yml_yesil`). Kapı istisnaları yine yalnız dosya adına bağlıdır; K1–K7 öteki dosyalarda değişmedi.

**B. `kapi.py` ve `sayim.py`**

6. **Dinamik taban** (denetçi 7372425661, yön (c)) — etkin taban her ortam için max(`main`'deki `taban.json`, `main` ucunun doğrulanmış yeşil push koşusundaki `sayim-ozet`). `main` koşusu PR koşusuyla aynı kimlik denetimlerinden geçer (iş akışı kimliği ve yolu, olay, dal, depo, `display_title` = `ci <main ucu>`, koşuyu yazan uygulama); yoksa, kırmızıysa ya da belirsizse kapalı-hata (`main-ci-yok`, `main-kirmizi`, `main-ci-belirsiz`). PR sayımı yalnız doğrulanmış PR koşusunun `sayim` işinin tek `sayim-ozet` notundan okunur (iş tek ve yeşil, not tek ve `notice`, ileti negatif olmayan tamsayılı JSON); PR gövdesi, başlığı ya da başka işin notu kaynak değildir. PR etkin tabanın altındaysa `sayim-dustu`. `taban-geride` artık bilgidir: #230 gibi test ekleyen bir birleşme öteki PR'ları kırmızı yapmaz. Fixture'lar: `taban-geride-pr-esit` (yeşil + bilgi), `sayim-dustu-*` (2), `pr-sayim-*` (6), `baska-isin-notu-kaynak-degil`, `pr-govdesi-sayim-kaynak-degil`, `main-sayim-*` (2), `main-ci-*` (3).
7. **Yinelenen test kimliği** — `sayim.py` her kimliği bir kez sayar; yinelenen ya da kimliksiz (bool, metin dahil) `testStart`/`testDone` kırmızıdır ve sayacı artırmaz. Okunamayan TRX ve sayısal olmayan sayaç kırmızı. Fixture `.github/ci/fixtures/sayim-raporlari.json` (12 rapor), test `test_bekci.py` `SayimRaporlari`.
8. **Sahte `run-name`** — `ci.yml`'deki `run-name`'i sabit bir SHA'ya çeviren PR R3'tür ve onaysız yeşil alamaz (`sahte-run-name-ci-yml-onaysiz`; `onay-yok`). Başlığı başka SHA'ya çeviren PR'ın canlı negatifi GP-06'ya bırakıldı (Ertelenen bulgular).

## Düzeltme turu 1

Mimar 7375347886 (madde 1–4) ve 7375482644 (madde 5–8); denetçi `GP-04b/TESLIM/T1` CHALLENGE (PR #277, 7375424605). Kapsam ve kısıtlar aynı; `kapi.yml` değişmedi, `Ayristirici` büyütülmedi.

1. **`ref-denetimi` tam eşitlik (KP8).** İş tek adımdır; ref adımı `if:` ve `shell:` taşımaz; env tam olarak `KOSU_REF`, `KOSU_SHA`, `DEPO`, `GH_TOKEN` ve gerçek değerleri (`REF_ORTAMI`); `run` gövdesi `REF_GOVDESI` sabitine satır satır eşit (bulunma denetimi kaldırıldı). Negatifler: `ref-govde-exit-0`, `ref-govde-kosu-ref-ezme`, `ref-govde-if-false`, `ref-adimi-shell`, `ref-oncesi-ek-adim`, `ref-env-ek-anahtar`.
2. **Checkout adımında `env:` yok (KP4).** Negatifler: `checkout-env-input-repository`, `ikinci-checkout-env-input-repository`.
3. **`kapi-hukum` `if: ${{ false }}` zorunlu (KP8).** Negatif: `hukum-kosulu-silindi`.
4. **Rapor düzeltmesi.** "Ertelenen bulgular"daki sayım düşüşü cümlesi koda uyduruldu (etkin taban `taban.json` düşürülerek inmez).
5. **`runs-on` sabit (yeni KP10).** Her işte tam `ubuntu-latest`. Negatifler: `kosucu-self-hosted`, `kosucu-dizi`.
6. **`create-github-app-token` girdileri sabit (yeni KP11).** `with:` tam olarak `app-id`, `private-key`, `permission-checks` ve gerçek değerleri; adım `env:` taşımaz. Negatifler: `belirtec-owner`, `belirtec-repositories`, `belirtec-contents-write`, `belirtec-checks-degeri`, `belirtec-env`.
7. **Sır araması büyük/küçük harfe duyarsız (K6, KP6).** İzinli tek biçim yine tam `${{ secrets.KAPI_UYGULAMA_ANAHTARI }}`. Negatifler: `sir-buyuk-harf-ortamsiz` (KP6), `sir-karisik-harf-baska` (K6).
8. **Dinamik taban kapalı-hata tamamlama (`kapi.py`).** (a) `main_kosusu` beklenen her işin (`ayar.json` `beklenen_isler`, PR koşusuyla aynı liste) tekil ve `success` olduğunu doğrular; değilse `main-ci-is-eksik` / `main-ci-is-basarisiz` ve sayım okunmaz. (b) `sayim_notu` yinelenen JSON anahtarını reddeder (`object_pairs_hook`). (c) `taban.json`'daki her ortam hem `main` hem PR sayımında olmalı (zaten vardı; `main` tarafı için fixture eklendi). Senaryolar: `main-ci-is-eksik`, `main-ci-is-atlandi`, `main-ci-is-yinelenen`, `pr-sayim-yinelenen-anahtar`, `main-sayim-yinelenen-anahtar`, `main-sayim-ortam-eksik`; `temel.json`'daki `main` koşusuna beklenen beş iş eklendi, `main-sayim-isi-kirmizi` artık `main-ci-is-basarisiz` bekler.

Yeni 18 mutasyon, eskileriyle birlikte (toplam 93) hem düz hem eşit girintili biçimde koşar. `REF_GOVDESI`, `REF_ORTAMI` ve `KAPI_BELIRTEC_GIRDILERI` sabitleri yazımda gerçek `kapi.yml` metniyle karakter karakter karşılaştırıldı (test değil, veri denetimi).

## Plandan sapmalar

- **Ayrıştırıcı yazıldı.** Issue "amaç ayrıştırıcı yazmak değil, tanınmayan her biçimi reddetmektir" der. B1 ve B2 satır girintisiyle güvenle karşılanamadığı için (aynı girintili dizi, `with:`/`env:` ayrımı) kapi.yml'yi yaklaşık 230 satırlık dar bir alt küme okuyucusuyla ağaca çevirdim. Okuyucu tam YAML değildir; alt kümenin dışındaki her biçim KP9'dur, yani "tanınmayanı reddet" ilkesi korunur. `bekci.py` farkı bu yüzden "dar dilim" beklentisinin üstündedir (mimar notu 7374466745). Okuyucu bu işin ötesinde büyütülmemeli; kapi.yml'ye yeni bir biçim gerekirse önce KP9 izin listesine bakılır.
- **sayim testleri `test_bekci.py` içinde.** İzinli kapsamda `test_sayim.py` yok; sayım negatifleri `test_bekci.py`'deki ayrı sınıfta, verisi `.github/ci/fixtures/` altında.
- **Yerelde hiçbir şey koşturulmadı.** Fixture `eski` metinlerinin kapi.yml'de bulunduğu yalnız yazım sırasında metin olarak denetlendi; kanıt `ci` koşusudur.

## Sorunlar

- Çözülen: önceki oturumun iki bağlam devri durması (araç engeli; plan engeli değil). Commit'lenmemiş fark kaybolmadan incelendi ve itildi.
- Çözülen: `06289f8`'in koşusunda (47082777666) `ci-kopru` kırmızı: `ImportError: Failed to import test module: test_bekci` / `SyntaxError: unterminated string literal (detected at line 59)`. Yazım sırasında `test_bekci.py`'deki `"\n"` kaçışları gerçek satır sonuna dönmüştü; `55fc255` ile düzeltildi, sonraki koşuda yeşil.
- Açık: yok.

## Ertelenen bulgular

- GP-06: başlığı (`display_title`/`run-name`) başka SHA'ya çeviren PR'ın canlı negatifi; eski denetimin iptali, DUR ve onay yarışları, kimlik ayrımı, hedef dal değişimi, eski birleşimin yeniden oynatılması (issue gövdesi "Bu işin dışında").
- `bekci.py` bu işten sonra da güvenlik sınırı değildir; asıl sınır `main`'e açık ortam ve kural kümesidir (GP-01, GP-05).
- Sayımı bilerek düşen PR (test silme) için otomatik istisna yoktur ve `taban.json`'u düşürmek de yol açmaz: etkin taban max(`taban.json`, `main` sayımı) olduğundan `main` sayımının altına inen PR, `taban.json` ne olursa olsun yeşil alamaz. Kasıtlı test sayısı azaltımı ayrı, R3 gerekçeli bir politika kararıdır (mimar 7375482644). TRX'te yinelenen `executionId` ve tutarlı sahte rapor GP-06 negatifidir.

## İlyas'tan beklenen

- Denetçi ACCEPT'inden sonra PR #277'nin birleştirilmesi (Y-033 (4)); birleşmeden sonra `main`'den `kapi` anahtarsız kuru koşusu (dispatch) ve sonucun #276'ya kaydı.

## Mimara sorular

- `bekci.py` okuyucusunun boyutu (yukarıdaki sapma) teslimde kabul edilebilir mi, yoksa ayrı bir sadeleştirme işi mi istenir?
