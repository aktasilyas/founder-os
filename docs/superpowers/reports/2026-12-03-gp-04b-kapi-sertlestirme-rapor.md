# GP-04b: kapı sertleştirme — rapor

Issue #276 (plan: issue gövdesi; yetki Y-033 (1)–(2), kurucu kararı "GP-04 yoluyla", 3 Aralık 2026, mimar kaydı 7373978408). Dal `is/276-gp-04b-kapi-sertlestirme`, taban `4ddd344482c21bad1e2a4f8961c4901080996d84` (`origin/main`, başlatma anı; sürdürmede yeniden doğrulandı). Taslak PR #277. Yazan: Claude Code uygulayıcı oturumu `fos-is-276` (yerel worktree). Derleme ve test yalnız GitHub koşucusunda; yerelde hiçbir test ya da betik koşturulmadı.

## Durum

Bitti — denetçinin aynı HEAD ACCEPT'ini ve İlyas'ın kabulünü bekliyor. PR #277 taslak. Teslim kanıtı, bu rapor commit'inden sonra PR HEAD'i için güncel `main` birleşiminde koşan tam `ci` koşusudur (altı iş, `display_title` = birleşim SHA'sı); bağlantısı ve SHA'ları issue #276'daki son `[Uygulayan]` yorumundadır. Önceki HEAD `55fc255`'in koşusunda (47083137976) `ci-kopru` yeşildi: `.github/ci` 9 test, `.github/kapi` 28 test, bütün alt testler dahil. Ardından denetçinin aynı HEAD ACCEPT'i ve kurucu birleştirmesi (Y-033 (4)); birleşmeden sonra `main`'den anahtarsız kuru koşu (dispatch) kurucu/CTO işidir.

## Kaldığı yer

- Oturum iki kez bağlam devri eşiğinde durdu (mimar kaydı 7374466745). Bağlam temizlenen yeni turda commit'lenmemiş fark incelendi, kapılar yeniden denetlendi (`origin/main` hâlâ `4ddd344`), fark iki commit'e bölünerek itildi, eksik negatifler yazıldı.
- Commit'ler: `ba82561` (kapi.py, sayim.py, kapi fixture'ları), `b88edeb` (bekci.py), `06289f8` (bekci ve sayim negatifleri, test_bekci.py), `690d527` (rapor), `55fc255` (test_bekci.py sözdizimi düzeltmesi), ardından bu rapor güncellemesi.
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
- Sayımı bilerek düşen PR (test silme) için otomatik istisna yoktur; böyle bir PR kurucu kararı ve `taban.json`/test değişikliğiyle ayrı yürür.

## İlyas'tan beklenen

- Denetçi ACCEPT'inden sonra PR #277'nin birleştirilmesi (Y-033 (4)); birleşmeden sonra `main`'den `kapi` anahtarsız kuru koşusu (dispatch) ve sonucun #276'ya kaydı.

## Mimara sorular

- `bekci.py` okuyucusunun boyutu (yukarıdaki sapma) teslimde kabul edilebilir mi, yoksa ayrı bir sadeleştirme işi mi istenir?
