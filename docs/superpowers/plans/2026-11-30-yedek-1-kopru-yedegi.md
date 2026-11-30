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

   **Ortak kurallar (R2).**
   - **Kaynak:** `Mode=ReadOnly`, `Pooling=False` ile açılır. Dosya yoksa SQLite onu oluşturmaz; sonuç `SourceMissing`.
   - **Aynı dosya:** kaynak ile hedefin tam yolu aynıysa sonuç `SameFile`. Windows'ta karşılaştırma büyük/küçük harf duyarsızdır.
   - **Bağlantılı yol:** hedefin klasörü ya da hedef bir bağlantı veya yeniden ayrıştırma noktasıysa (`FileAttributes.ReparsePoint`) sonuç `UnsafePath`.
   - **Atomik yayın:** çıktı önce hedefle aynı klasörde `<hedef>.tmp-<guid>` dosyasına `FileMode.CreateNew` ile yazılır. Bütün denetimler geçerse `File.Move(geçici, hedef, overwrite: false)` ile yayınlanır.
   - **Var olan hedef:** hedef, `-wal` ya da `-shm` dosyalarından biri varsa ya da taşıma sırasında belirdiyse sonuç `DestinationExists`. Hiçbir dosyanın üzerine yazılmaz; var olan dosyaların baytları değişmez.
   - **Temizlik:** hata durumunda yalnız o çağrının kendi geçici dosyası ve onun yan dosyaları silinir.
   - **Güven sınırı:** aynı klasörde eşzamanlı başka bir yazanın yarışı bu düzeyde karşılanır. Daha güçlü bir güvence verilemiyorsa bu rapora sınır olarak yazılır. Güvenli bir yol bulunamazsa uygulayıcı "takıldı" der ve durur.
   - **Köprü veritabanı kimliği:** `integrity_check` tek başına kimlik sayılmaz. Bir dosya ancak üç koşul birlikte tutarsa köprü veritabanıdır:
     - `integrity_check` tam olarak `ok`, `foreign_key_check` boş;
     - `projects`, `jobs`, `features`, `goals`, `events` tablolarının hepsi var;
     - `user_version` 1 ile `Migrations.CurrentVersion` arasında.

     Boş, ilgisiz ya da bozuk dosyanın sonucu `NotBridgeDatabase` ya da `IntegrityFailed`. Daha yeni sürümün sonucu `NewerSchema`.

   **`BackupResult Backup(string sourceDbPath, string destinationPath)`**
   - Kaynağın köprü veritabanı kimliği önce denetlenir, kopya yayından önce yeniden denetlenir.
   - Sonuç `user_version` değerini ve tablo başına satır sayısını taşır.

   **`RestoreResult Restore(string backupPath, string targetDbPath)`**
   - Önce yedeğin kimliği denetlenir.
   - Kopya aynı atomik yolla boş hedefe yayınlanır.
   - Geri yükleme geçiş yapmaz. Eski sürümden alınmış bir yedek, ilk açılışta `SqliteJobStore` (`Migrations.Apply`) tarafından bugünkü sürüme geçirilir. Bu davranış testle gösterilir.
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
  - **Eşzamanlı çağrı:** aynı hedefe eşzamanlı iki çağrıdan tam biri başarılı olur. Hedef tutarlı kalır, artık geçici dosya kalmaz.
  - **Geçersiz kaynak ya da yedek:** eksik kaynak ya da yedek (dosya oluşmaz), başlığı bozuk dosya, sayfası kırpılmış dosya, açılabilen ama boş ya da ilgisiz bir SQLite dosyası ve `CurrentVersion + 1` sürümlü yedek. Her biri kendi sonucunu verir, başarı dönmez, kullanılabilir görünen bir hedef bırakılmaz.
  - **Geri yükleme sonrası:** ham SQLite ile açılınca `foreign_key_check` temizdir. Sonra `SqliteJobStore` ile açılır; projeler, işler ve olaylar ile `source_idea_id` aynıdır. Olay tetikleyicileri hâlâ UPDATE ve DELETE'i reddeder. Kaynak ve yedek okunabilir kalır.
  - **Eski sürümlü yedek:** v4 fikstüründen alınmış yedek geri yüklenir. İlk açılışta v6'ya geçer.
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
