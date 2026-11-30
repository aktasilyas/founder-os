# YEDEK-1: köprü veritabanı için tutarlı yedek ve geri yükleme (Codex)

- **Sınıf:** `risk:orta`. Yeni komut satırı yolu eklenir, taze şema dosyası güncellenir. Sentetik geçici veritabanları kullanılır.
- **Yetki:** `YETKILER.md` Y-027 ve Y-028.
- **Uygulayan:** Codex (Codex Cloud), tek görev.
- **Dal:** Codex'in açtığı `is/<no>-yedek-1`.
- **Rapor:** `docs/superpowers/reports/2026-11-30-yedek-1-kopru-yedegi-rapor.md`, PR içinde.
- **Bağımlılık:** TESLİM-1 (#150) birleşmiş olmalı. Codex için tek yazan yeri var.

## Beş satır

- **Sonuç:** Köprü iki komut kazanır.
  - `yedek <hedef>`: yapılandırılmış veritabanının tutarlı kopyasını SQLite'ın çevrimiçi yedekleme yoluyla alır, kopyada `integrity_check` koşar.
  - `geri-yukle <yedek> <hedef>`: yedeği denetler, sonra boş bir hedefe geri yükler.

  Bu iki komutla web sunucusu başlamaz. `Schema.sql` v6'yı tarif eder.
- **Neden:** Denetçinin şartı (PR #142): sonraki şema işinden önce WAL dahil tutarlı yedek, `integrity_check` ve geri yükleme denemesi gerekir. Kurucunun v5 yedeği yalnız `.db` dosyası, WAL'sız ve güvenilmez. Bugün köprüde yedek kodu yok.
- **En küçük kanıt:** WAL'da duran veriyle alınan yedek o veriyi taşır. Bozuk yedek geri yüklenmez. Şema eşitliği testi yeşil.
- **Maliyet:** Codex'te tek görev, tahmini 45–60 dk. Kurucu yükü: görevi başlatmak.
- **Kapsam dışı:** kurucunun canlı veritabanında ya da var olan yedeğinde komut çalıştırmak (ayrı adım, kurucu başındayken), zamanlanmış yedek, işletim sistemi işlemleri.

## Sözleşme

1. **`Infrastructure/SqliteBackup.cs` (yeni).**
   - `BackupResult Backup(string sourceDbPath, string destinationPath)`
     - Hedef dosya ve hedefin `-wal`/`-shm` dosyaları varsa yedek alınmaz: sonuç `DestinationExists`. Hiçbir dosyanın üzerine yazılmaz.
     - Kaynak `Pooling=False` ile açılır. `SqliteConnection.BackupDatabase` ile hedefe kopyalanır.
     - Hedefte `PRAGMA integrity_check` `ok` dönmezse sonuç `IntegrityFailed` olur ve hedef silinir.
     - Sonuç `user_version` değerini ve tablo başına satır sayısını taşır.
   - `RestoreResult Restore(string backupPath, string targetDbPath)`
     - Önce yedekte `integrity_check` koşar. Başarısızsa geri yükleme yapılmaz.
     - Hedef dosyalardan biri varsa sonuç `DestinationExists`.
     - `user_version` `Migrations.CurrentVersion` değerinden büyükse sonuç `NewerSchema`.
     - Geri yükleme `BackupDatabase` ile yapılır. Hedef sonra `SqliteJobStore` ile açılabilmelidir.
2. **Komut satırı.** `Program.cs`'te `BridgeOptions` yapılandırmadan okunduktan sonra ve `builder.Build()`'den önce, `args[0]` `yedek` ya da `geri-yukle` ise test edilebilir bir `BackupCommand.Run(args, options, TextWriter)` çağrılır ve program çıkış koduyla biter. Web sunucusu kurulmaz. `CreateBuilder(args)` bu argümanları yapılandırma sanmaz; sanıyorsa bu "takıldı" sayılır.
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

- [ ] **Görev 1, yedek ve geri yükleme (sözleşme 1).** Testler önce, `TempDb` ve `TempDir` ile. Test durumları:
  - Açık tutulan bir bağlantıyla WAL'a yazılan ve henüz `checkpoint` edilmemiş satırlar yedekte bulunur.
  - Hedef varsa yedek alınmaz ve var olan dosya bayt bayt aynı kalır.
  - Bozulmuş yedek (dosyanın ortasından bayt değiştirilmiş) geri yüklenmez.
  - Dolu hedefe geri yükleme yapılmaz.
  - Daha yeni `user_version` taşıyan yedek reddedilir.
  - Geri yüklenen veritabanı `SqliteJobStore` ile açılır; projeler ve olaylar aynıdır.
  - Olay tetikleyicileri geri yüklemeden sonra da işler.
- [ ] **Görev 2, komut ve şema (sözleşme 2–4).**
  - `BackupCommand` testleri: iki komut, eksik argüman, çıkış kodları.
  - Taze veritabanı `user_version = 6` ve `source_idea_id` sütununu taşır.
  - v1–v4 fikstürleri v6'ya geçer.
  - Şema eşitliği testi yeşil.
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
