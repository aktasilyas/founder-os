# YEDEK-1: köprü veritabanı için tutarlı yedek ve geri yükleme (Codex)

- **Sınıf:** `risk:orta`. Yeni komut satırı yolu eklenir, taze şema dosyası güncellenir. Sentetik geçici veritabanları kullanılır.
- **Yetki:** `YETKILER.md` Y-027 ve Y-028.
- **Uygulayan:** Codex (Codex Cloud), tek görev.
- **Dal:** Codex'in açtığı `is/<no>-yedek-1`.
- **Rapor:** `docs/superpowers/reports/2026-11-30-yedek-1-kopru-yedegi-rapor.md`, PR içinde.
- **Bağımlılık:** TESLİM-1 (#150) birleşti (PR #160, `58c1340`). Codex yazan yeri boş.

## Beş satır

- **Sonuç:** Köprü iki komut kazanır.
  - `yedek <hedef>`: yapılandırılmış veritabanının tutarlı kopyasını SQLite'ın çevrimiçi yedekleme yoluyla alır, kopyada `integrity_check` koşar.
  - `geri-yukle <yedek> <hedef>`: yedeği denetler, sonra boş bir hedefe geri yükler.

  Bu iki komutla web sunucusu başlamaz. `Schema.sql` v6'yı tarif eder.
- **Neden:** Denetçinin şartı (PR #142): sonraki şema işinden önce WAL dahil tutarlı yedek, `integrity_check` ve geri yükleme denemesi gerekir. Kurucunun v5 yedeği yalnız `.db` dosyası, WAL'sız ve güvenilmez. Bugün köprüde yedek kodu yok.
- **En küçük kanıt:** WAL'da duran veriyle alınan yedek o veriyi taşır. Bozuk yedek geri yüklenmez. Şema eşitliği testi yeşil.
- **Maliyet:** Codex'te tek görev, tahmini 60–90 dk. Kurucu yükü: görevi başlatmak.
- **Kapsam dışı:** kurucunun canlı veritabanında ya da var olan yedeğinde komut çalıştırmak (ayrı adım, kurucu başındayken), zamanlanmış yedek, işletim sistemi işlemleri.

## Sözleşme

1. **`Infrastructure/SqliteBackup.cs` (yeni).** Kopyalama motoru SQLite'ın kendi `SqliteConnection.BackupDatabase` yoludur; kendi kopyalama kodu yazılmaz.

   **Ortak kurallar (R3).**
   - **Kaynak:** `Mode=ReadOnly`, `Pooling=False` ile açılır. Dosya yoksa SQLite onu oluşturmaz; sonuç `SourceMissing`.
   - **Aynı dosya:** kaynak ile hedefin tam yolu aynıysa sonuç `SameFile`. Windows'ta karşılaştırma büyük/küçük harf duyarsızdır.
   - **Bağlantılı yol (R3):** hedefin tam yolunun her bileşeninde (kökten hedefin klasörüne kadar) ve kaynakta `FileAttributes.ReparsePoint` aranır. Biri bile bağlantı ya da yeniden ayrıştırma noktasıysa sonuç `UnsafePath` olur ve hiçbir şey yazılmaz.
   - **Aynı dosya ve sert bağlantı:** hedef var olmamalı (aşağıda). Var olmayan bir dosya kaynağa sert bağlantı olamaz. Bu yüzden tam yol eşitliği yalnız açık hata iletisi içindir, güvence o kuraldan gelir.
   - **Atomik yayın:**
     - Çıktı önce hedefle aynı klasörde `<hedef>.tmp-<guid>` dosyasına `FileMode.CreateNew` ile yazılır.
     - Bütün denetimler geçerse `File.Move(geçici, hedef, overwrite: false)` ile yayınlanır.
   - **Var olan hedef:**
     - Yayından önce hedef ya da onun `-wal` ya da `-shm` dosyası varsa sonuç `DestinationExists`.
     - Yayından hemen sonra bu yan dosyalar yeniden denetlenir. Çağrının kendisinin oluşturmadığı bir yan dosya belirdiyse sonuç `UnsafePath` olur ve çağrının az önce yayınladığı kendi dosyası geri alınır (silinir).
     - Hiçbir durumda başkasının dosyasının üzerine yazılmaz ya da başkasının dosyası silinmez.
   - **Temizlik:** hata durumunda yalnız o çağrının kendi oluşturduğu dosyalar silinir: geçici dosya, onun yan dosyaları, gerekirse az önce yayınladığı hedef.
   - **Güven sınırı (R3, açıkça daraltıldı):**
     - Güvence yalnız şu varsayımla verilir: hedef klasör kurucunun güvendiği bir klasördür ve oraya dışarıdan başka bir yazan yazmaz.
     - Eşzamanlılık güvencesi yalnız aynı protokolü kullanan çağrılar arasındadır. İki çağrı aynı hedefe yarışırsa tam biri başarılı olur.
     - Dış bir yazanın yan dosya oluşturmasını atomik olarak engelleme iddiası **yoktur**. Böyle bir durum yayından sonraki denetimde yakalanırsa çağrı kapalı tarafta kalır (fail-closed), yakalanmazsa bu kapsam dışıdır.
     - Bu sınır README'ye ve rapora yazılır.
     - Bu iş canlı veritabanı kullanımı ya da yalıtım güvenliği onayı değildir.
   - **Köprü veritabanı kimliği (R3):** bu dilim yalnız **v5 ve v6** yedeklerini kabul eder. Bir dosyanın köprü veritabanı sayılması için üç koşulun hepsi tutmalıdır:
     1. `integrity_check` tam olarak `ok` dönmeli ve `foreign_key_check` boş olmalı.
     2. `user_version` 5 ya da 6 olmalı.
     3. O sürümün asgari yapısı tam olmalı:
        - `projects`, `jobs`, `features`, `goals` ve `events` tabloları var;
        - `Schema.sql`'deki bütün sütunlar var (v6'da `projects.source_idea_id` dahil);
        - `events` tablosunun UPDATE ve DELETE'i reddeden iki tetikleyicisi var.

     Beklenen sütunlar şemadan türetilen sabit bir listedir. Uygulayıcı bu listeyi `Schema.sql` ile `Migrations.cs`'ten çıkarır ve bir testle şemaya bağlar.

     Sürüme göre sonuçlar:

     | Durum | Sonuç |
     |---|---|
     | `user_version` 0–4 (eski) | `UnsupportedSchema` |
     | `user_version` 6'dan büyük | `NewerSchema` |
     | Boş ya da ilgisiz dosya | `NotBridgeDatabase` |
     | Bozuk dosya | `IntegrityFailed` |

     Eski sürüm geçiş testleri (`MigrationTests`) olduğu gibi kalır.

   **`BackupResult Backup(string sourceDbPath, string destinationPath)`**
   - Önce kaynağın kimliği denetlenir.
   - Kopya geçici dosyaya alınır ve kimliği yeniden denetlenir.
   - Kopya `SqliteJobStore` ile açılabilir mi diye bakılır: bunun için çağrıya ait ikinci bir geçici kopya açılır, sonra silinir. Yayınlanan dosya kaynağın birebir kopyasıdır ve geçiş görmez.
   - Sonuç `user_version` değerini ve tablo başına satır sayısını taşır.

   **`RestoreResult Restore(string backupPath, string targetDbPath)`**
   - Önce yedeğin kimliği denetlenir.
   - Yedek geçici dosyaya kopyalanır. Geçici dosya yayından önce `SqliteJobStore` ile açılır; v5 yedek bu adımda v6'ya geçer. Ardından geçici dosyanın v6 kimliği denetlenir.
   - Bütün denetimler geçerse geçici dosya aynı atomik yolla boş hedefe yayınlanır.
2. **Komut satırı.** `Program.cs`'te, `BridgeOptions` yapılandırmadan okunduktan sonra ve `builder.Build()`'den önce, tek bir satır `BackupCommand.TryRun(args, options, Console.Out, out var exitCode)` çağırır.
   - `true` dönerse program `exitCode` ile biter. Sunucu, işçi ve eşleştirme başlamaz.
   - `TryRun` yalnız `args[0]` `yedek` ya da `geri-yukle` olduğunda `true` döner. Öteki argümanlarda `false` döner ve bugünkü yol değişmez.
   - Argüman sayısı eksik ya da fazlaysa kullanım satırı yazılır ve çıkış kodu 1 olur.
   - Çıktı her durumda Türkçe tek satırdır: yığın izi, belirteç ve sır yazılmaz.
   - `CreateBuilder(args)` bu argümanları yapılandırma sanıyorsa iş "takıldı" sayılır.
   - `yedek` için kaynak, yapılandırmadaki `Bridge:DbPath` değeridir.
   - Çıkış kodu: başarıda 0, öteki her sonuçta 1. Sonuç Türkçe tek satırla yazılır.
   - Belirteç, yol dışında kullanıcı bilgisi ya da sır yazılmaz.
   - Öteki argümanlarda bugünkü davranış değişmez.
3. **Şema v6.**
   - `Schema.sql`: `projects` tablosunun son sütunu olarak `source_idea_id TEXT` eklenir; başlık "v6" olur.
   - `Migrations.cs`: taze veritabanında `V5ToV6` koşmaz, var olan veritabanında koşar.
   - `MigrationTests` içindeki taze/geçirilmiş şema eşitliği testi değişmeden geçer.
4. **README.** Yeni "Yedek" bölümü eklenir.
   - Komutlar.
   - Köprü kapalıyken çalıştırma önerisi.
   - Geri yüklemenin boş hedefe yapıldığı ve `Bridge__DbPath` ile o hedefin gösterildiği.
   - Yalnız v5 ve v6 yedeklerinin kabul edildiği ve güven sınırı (güvenilen, dış yazana kapalı klasör).

   Eskimiş "v4" satırları v6 olarak düzeltilir.

## Kapsam

**Değişir:**
- `bridge/src/FounderOs.Bridge/Infrastructure/SqliteBackup.cs` (yeni)
- `bridge/src/FounderOs.Bridge/Infrastructure/BackupCommand.cs` (yeni)
- `bridge/src/FounderOs.Bridge/Infrastructure/Schema.sql`
- `bridge/src/FounderOs.Bridge/Infrastructure/Migrations.cs` (yalnız taze yol)
- `bridge/src/FounderOs.Bridge/Program.cs` (yalnız baştaki yönlendirme)
- `bridge/README.md`
- `bridge/tests/FounderOs.Bridge.Tests/**`
- rapor

**Dokunulmaz:** `bridge/src/**` içindeki öteki dosyalar, `bridge/roles/**`, `bridge/AGENTS.md`, `mobile/**`, `src/**`, paket ve kilit dosyaları, `global.json`, yönetim belgeleri.

## Görevler

- [ ] **Görev 1, yedek ve geri yükleme (sözleşme 1).** Testler önce yazılır, `TempDb` ve `TempDir` ile. Codex CTO'nun #156 yorum 7280448869'daki matrisi bu listeye dahildir.
  - **WAL içeriği:** otomatik checkpoint kapalıyken yazan bağlantı açık tutulur ve bir işaret satırı commit edilir. Testte WAL'ın dolu olduğu doğrulanır. Bu satır yedekte bulunur. Commit edilmemiş açık bir işlemin satırı yedekte bulunmaz.
  - **Var olan hedef:** hedef, yalnız `-wal` ya da yalnız `-shm` varsa sonuç `DestinationExists`; var olan dosyalar bayt bayt aynı kalır. Kaynakla aynı yol için sonuç `SameFile`.
  - **Eşzamanlı çağrı:** aynı protokolü kullanan, aynı hedefe eşzamanlı iki çağrıdan tam biri başarılı olur. Hedef tutarlı kalır, artık geçici dosya kalmaz.
  - **Dış yan dosya:** yayından hemen önce hedefin `-wal` dosyası testte yapay olarak oluşturulur (yayın sonrası denetimi tetikleyen bir test kancasıyla). Sonuç `UnsafePath` olur; çağrının yayınladığı dosya geri alınır, dış dosyaya dokunulmaz.
  - **Bağlantılı yol:** hedefin üst klasörlerinden biri bağlantı noktası (Windows'ta junction; oluşturulamıyorsa test görünür biçimde atlanır ve rapora yazılır) olunca sonuç `UnsafePath`.
  - **Geçersiz kaynak ya da yedek:** eksik kaynak ya da yedek (dosya oluşmaz), başlığı bozuk dosya, sayfası kırpılmış dosya, açılabilen ama boş ya da ilgisiz bir SQLite dosyası, `CurrentVersion + 1` sürümlü yedek ve v4 fikstüründen alınmış yedek (`UnsupportedSchema`); bir sütunu ya da `events` tetikleyicisi eksik v6 dosyası (`NotBridgeDatabase`). Her biri kendi sonucunu verir, başarı dönmez, kullanılabilir görünen bir hedef bırakılmaz.
  - **Geri yükleme sonrası:** ham SQLite ile açılınca `foreign_key_check` temizdir. Sonra `SqliteJobStore` ile açılır; projeler, işler ve olaylar ile `source_idea_id` aynıdır. Olay tetikleyicileri hâlâ UPDATE ve DELETE'i reddeder. Kaynak ve yedek okunabilir kalır.
  - **Eski sürümlü yedek:** yeni `bridge-v5` fikstüründen alınmış yedek geri yüklenir; hedef yayından önce v6'ya geçmiş olarak yayınlanır, satırlar korunur, `source_idea_id` null olur.
- [ ] **Görev 2, komut ve şema (sözleşme 2–4).**
  - **`BackupCommand` testleri:**
    - İki komut, boşluk içeren geçici yollarla çalışır.
    - Eksik ya da fazla argüman, var olan hedef ve bozuk girdi doğru sonucu verir.
    - Çıkış kodu başarıda 0, hatada 1.
    - Çıktı tek satırdır.
    - `TryRun`, sunucuya ait argümanlarda `false` döner.
  - **Taze veritabanı:** `user_version = 6` ve tek bir `source_idea_id` sütunu taşır.
  - **Geçişler:**
    - v1–v4 fikstürleri v6'ya geçer.
    - Yeni fikstür: `Fixtures/bridge-v5.db` ve `bridge-v5-data.sql`, v4 fikstürleriyle aynı biçimde. Değiştirilmeden önceki `Schema.sql` metninden üretilir; üretim adımı raporda yazar.
    - Dolu v5 → v6 geçişinde satırlar korunur; eski kayıtlarda `source_idea_id` null olur.
    - Yeniden açılışta geçiş tekrar koşmaz.
  - **Şema eşitliği:** taze ve geçirilmiş şemanın eşitlik testi (sütun, indeks ve tetikleyici) yeşil.
- [ ] **Görev 3, teslim.** `bridge` klasöründe şu komutlar koşulur:
  - `dotnet restore --locked-mode`
  - `dotnet build -warnaserror`
  - `dotnet format --verify-no-changes`
  - `dotnet test FounderOs.Bridge.sln`

  Linux'ta beklenen: 0 başarısız, 3 görünür atlama. Test sayısı önce ve sonra rapora yazılır. PR açılır; `main`'e push edilmez, yorum yazılmaz.

## Global Constraints

- Kök `AGENTS.md` ve `bridge/AGENTS.md` geçerlidir.
- Köprü çalıştırılmaz. Gerçek ya da canlı veritabanına dokunulmaz; testler yalnız geçici sentetik dosyalarla yapılır.
- Yeni paket yok.
- Kullanıcıya gösterilen her yeni metin `ApiMessages` ya da komutun kendi sabitlerinde, Türkçe olur.
- En çok bir düzeltme turu yapılır.
- Sözleşmeyle kod çelişirse rapora "takıldı" yazılır ve durulur.

## Kabul

Mimar farkı okur ve `dotnet test`'i Windows'ta kendi kopyasında koşar. Codex CTO'nun teslim matrisi raporla karşılaştırılır. `risk:orta`: aynı SHA için denetçinin ACCEPT'i de aranır. Birleştirme: Y-027 şart 6.
