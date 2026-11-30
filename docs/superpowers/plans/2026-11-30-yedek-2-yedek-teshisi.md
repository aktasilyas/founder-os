# YEDEK-2: yedek teşhisinin ayrılması (Codex)

- **Sınıf:** `risk:orta`. Davranış değişmez; yalnız iç teşhis ayrışır. Sentetik geçici veritabanları kullanılır.
- **Yetki:** `YETKILER.md` Y-027 ve Y-028.
- **Uygulayan:** Codex (Codex Cloud), tek görev.
- **Dal:** Codex'in açtığı `is/<no>-yedek-2`.
- **Rapor:** `docs/superpowers/reports/2026-11-30-yedek-2-yedek-teshisi-rapor.md`, PR içinde.
- **Kaynak:** Codex CTO'nun taslağı (#6 yorum 7290597966); YEDEK-1 raporundaki açık bulgu.
- **Bağımlılık:** YEDEK-1 birleşti (PR #166). Codex yazan yeri boş.

## Beş satır

- **Sonuç:** `SqliteBackup` gerçek bütünlük reddini genel SQL ya da geçiş hatasından ayırır. Ayrım iç `Failure` alanında, redakte tür ve kodla taşınır.
- **Neden:** `IntegrityFailed` bugün hem PRAGMA'nın bulduğu tutarsızlığa hem genel SQLite kod 1'e ve `InvalidOperationException` yollarına veriliyor. Teşhis yanıltıcı.
- **En küçük kanıt:** üç sentetik girdi (aşağıda) üç ayrı teşhis üretir; durum, çıkış kodu ve geri alma değişmez.
- **Maliyet:** Codex'te tek görev, tahmini 45–60 dk. Kurucu yükü: görevi başlatmak.
- **Kapsam dışı:** canlı veritabanı ya da yedek kullanımı (ayrı kurucu kararı), `BackupCommand`, şema ve geçiş kodu.

## Kapsam

- `bridge/src/FounderOs.Bridge/Infrastructure/SqliteBackup.cs`
- `bridge/tests/FounderOs.Bridge.Tests/Infrastructure/SqliteBackupTests.cs`
- Rapor dosyası.

Başka dosya yok.

## Sözleşme

1. **Teşhis.** Mevcut iç `Failure` alanı sabit bir neden ve aşama taşır. Varsa istisna türü, HResult ve genişletilmiş SQLite kodu da eklenir. Doğrudan bütünlük ya da yabancı anahtar reddi, SQL ya da geçiş istisnasından ayrı bir neden alır.
2. **Redaksiyon.** İstisna iletisi, SQL metni, satır içeriği, dosya yolu ve yığın izi teşhise ve çıktıya girmez.
3. **Değişmeyenler.** Durum enum'u ve değerleri, CLI metni, 0/1 çıkış kodu, kaynağın salt okunur açılışı ve snapshot, denetim sırası, checkpoint, üzerine yazmama, yayın ve sahipliğe dayalı geri alma.
4. **Kabul matrisi.** Hem yedek hem geri yükleme için:
   1. Sentetik yabancı anahtar ihlali gerçek denetim reddi teşhisini alır.
   2. Bozuk ya da kırpılmış SQLite girdisi bugünkü durumunu korur.
   3. Şema kimliğini geçen ama `source_idea_id` sütunu zaten bulunan sentetik v5 fikstürü gerçek v5 → v6 SQL hatasına gider ve geçiş teşhisi alır.

   Üçünde de durum korunur, hedef yayımlanmaz ve çağrıya ait geçici dosya kalmaz.
5. **Regresyon.** Başarılı v5/v6, checkpoint, var olan hedef ve WAL/SHM/journal yarış testleri bugünkü beklentileriyle yeşil kalır.
6. **Redaksiyon testi.** Yol içeren bir istisna metni teşhise girmez.
7. **Fikstür havuzu.** Yalnız testin kendi dosyası için kapatılır.

## Görevler

1. Kabul matrisinin testlerini yaz; kırmızıyı gör.
2. Teşhisi ayır; testleri yeşile getir.
3. Raporu yaz; PR aç.

## Denetimler

`bridge` klasöründe:
- `dotnet restore --locked-mode`
- `dotnet build -warnaserror --no-restore`
- `dotnet format --verify-no-changes --no-restore`
- `dotnet test FounderOs.Bridge.sln --no-build --no-restore`

Windows ve Linux aynı uçta ayrı raporlanır. Bir düzeltme turu (Y-027 şart 7).

## Kabul

- Mimar farkı okur ve testleri kendi kopyasında koşar.
- Codex CTO test matrisini karşı kontrol eder (Y-028 a).
- `risk:orta`: aynı SHA için denetçinin ACCEPT'i de gerekir.
