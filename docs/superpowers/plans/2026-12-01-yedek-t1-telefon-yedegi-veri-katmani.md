# YEDEK-T1: Telefon veritabanı yedeği ve sentetik geri yükleme provası (veri katmanı)

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: veri bütünlüğü). Plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/201-yedek-t1` |
| Rapor | `docs/superpowers/reports/2026-12-01-yedek-t1-telefon-yedegi-veri-katmani-rapor.md` |
| Program | AUTONOMY-READY spec §4 "Veri"; program §3 (#201) |

## Beş satır

- **Sonuç:** Telefon veritabanı tek dosyaya tutarlı biçimde yazılır ve o dosyadan boş bir veritabanına geri yüklenir. Bozuk, eksik ya da yabancı dosya hiçbir şeyi değiştirmeden reddedilir.
- **Kural:** Yalnız veri katmanı ve testleri. Ekran, metin ve Ayarlar bağlantısı bu dilimde yok (çizilmiş ekran yok; `mobile/AGENTS.md` §14.6).
- **Neden:** Bugün telefonda yedek kodu yok; spec §4 yedeğin ayrı geri yükleme provasıyla kanıtlanmasını istiyor.
- **En küçük kanıt:** geçici dosya üzerinde v1–v5 sürümlerinden alınmış yedeğin geri yüklenip v5'e taşınması; satır satır eşitlik; ret vakalarında hedefin bayt bayt aynı kalması.
- **Kapsam dışı:** arayüz, paylaşım ve dosya seçici, son yedek tarihi (`app_settings`, şema v6), şifreleme, bulut, köprü belirteci (güvenli depoda kalır, yedeğe girmez), cihazda prova (ayrı kurucu adımı).

## Hazır seçenekler (K-028)

| Seçenek | Değerlendirme |
|---|---|
| **SQLite `VACUUM INTO` ile dosya kopyası** (seçilen) | SQLite'ın kendi tutarlı anlık görüntüsü; açık veritabanında çalışır, yeni paket istemez. Köprüdeki YEDEK-1/2 ile aynı yaklaşım ve aynı denetim sırası (`bridge/src/FounderOs.Bridge/Infrastructure/SqliteBackup.cs`, `Inspect`). Eski sürüm yedeği, var olan ve testli geçiş adımlarıyla (`stepByStep`) taşınır |
| KAPSAM §4.4 JSON dışa aktarma | Her şema sürümü için ayrı okuyucu ve yazıcı ister; tetikleyici ve kısıtlar dosyada taşınmaz; geçiş testleri yeniden kullanılamaz. KAPSAM §4.4'ün biçim satırı bu planla değişir; raporda sapma olarak yazılır ve mimar `KAPSAM.md`'yi ayrı PR ile günceller |
| Android otomatik yedeği | Bulut yedeğidir (kapsam dışı), geri yükleme provası denetlenemez. **Gözlem:** ana manifestte `android:allowBackup` yazılı değil; varsayılanın etkisi doğrulanmadı. Bu planda değiştirilmez, ayrı karar konusu |

## Üretici kaynakları (`main@7c76e78`)

| Olgu | Kaynak |
|---|---|
| Şema sürümü 5; adımlar 1→2, 2→3, 3→4, 4→5, her biri kendi transaction'ında | `mobile/lib/data/db/app_database.dart` |
| Kalıcı dosya `driftDatabase(name: 'founder_os')` ile açılır | `mobile/lib/data/db/open_database.dart` |
| `events` salt eklenir (iki tetikleyici); `idea_id` boş olabilir | `mobile/lib/data/db/schema.drift` |
| Sürüm başına üretilmiş şemalar ve geçici dosyada geçiş testleri | `mobile/test/drift/founder_os/` (`migration_test.dart`, `generated/`) |
| Olay türleri `backup.exported`, `backup.imported`; geri yükleme yalnız boş veritabanına | `docs/flutter/KAPSAM.md` §4.1, S4 |

## Davranış

**Yedek alma.** Açık veritabanından hedef yola `VACUUM INTO` ile yazar. Hedef zaten varsa üzerine yazmaz, reddeder. Yazılan dosya aşağıdaki denetimden geçmeden başarı dönmez; geçmezse dosya silinir. Başarıda aynı çağrıda `backup.exported` olayı (`actor='user'`) yazılır; olay yedeğin içinde yer almaz.

**Denetim (yedek ve geri yükleme ortak).** Dosya salt okunur açılır, sırayla: `PRAGMA integrity_check` tek satır `ok`; `PRAGMA foreign_key_check` satırsız; `user_version` 1–5 arası; o sürümün zorunlu tabloları var. Biri tutmazsa tür adı taşıyan bir ret döner (bozuk, yabancı anahtar, bilinmeyen sürüm, eksik tablo, okunamıyor). Ret metni dosya yolu ve satır içeriği taşımaz.

**Geri yükleme.** Sıra: (1) kaynak denetimden geçer; (2) hedef veritabanı boştur: `ideas`, `events`, `suggestions`, `decisions`, `idea_evidence`, `hypotheses`, `experiments`, `experiment_decisions` satırsız; değilse ret; (3) hedef bağlantı kapatılır, kaynak hedefin yanına geçici adla kopyalanır ve yeniden denetlenir, sonra tek yeniden adlandırmayla hedefin yerine geçer; (4) veritabanı açılır, geçiş adımları v5'e taşır, `backup.imported` olayı (`actor='user'`) yazılır. (1)–(3) arasındaki her rette hedef dosya bayt bayt aynıdır ve geçici dosya kalmaz.

Depo arayüzü `lib/domain/backup/`, gerçeklemesi `lib/data/backup/` altındadır; saat `Clock` ile gelir. Veritabanı dosyasının yolu ve aç/kapat işlevi parametredir (testte geçici dosya, uygulamada `app/` bağlar; bağlama bu dilimde yapılmaz).

## Vakalar

Hepsi geçici dizinde gerçek dosyalarla, `FixedClock` ve sentetik veriyle.

| # | Vaka | Beklenen |
|---|---|---|
| Y1 | v5 dolu veritabanı (dokuz tablo, olaylar dahil) → yedek → boş hedefe geri yükleme | Dokuz tablonun satırları kaynakla eşit; fark yalnız iki yedek olayı; tetikleyiciler çalışıyor (`events` UPDATE ve DELETE reddi) |
| Y2 | v1, v2, v3, v4 sürümünde kurulmuş veritabanının dosyası → geri yükleme | v5'e taşınır; ortak tabloların satırları korunur; `SchemaVerifier` v5 şemasını doğrular |
| Y3 | Hedef boş değil (tek fikir, tek olay; ayrı ayrı) | Ret; hedef bayt bayt aynı |
| Y4 | Kaynak bozuk: rastgele baytlar; kırpılmış dosya; sayfası bozulmuş geçerli dosya | Ret (bozuk ya da okunamıyor); hedef aynı; geçici dosya yok |
| Y5 | Kaynakta yabancı anahtar ihlali (kısıt kapalıyken eklenmiş yetim satır) | Ret (yabancı anahtar); hedef aynı |
| Y6 | `user_version` 0, 6 ve 999; zorunlu tablosu eksik dosya; SQLite olmayan dosya | Ret (bilinmeyen sürüm, eksik tablo, okunamıyor); hedef aynı |
| Y7 | Yedek hedefi zaten var; hedef dizin yazılamıyor | Ret; var olan dosya aynı; `backup.exported` yazılmaz |
| Y8 | Yedek alınırken veritabanı açık ve yazma sürüyor (yedekten hemen önce ve sonra ekleme) | Yedek, alındığı andaki tutarlı durumu taşır; denetimden geçer |
| Y9 | Ret metinleri | Dosya yolu, kullanıcı klasörü ve satır içeriği yok |
| P1 | Geri yüklemeden sonra normal kullanım (fikir ekleme, karar) | Çalışır; olaylar yazılır |

## Yazma kapsamı

- Yeni: `mobile/lib/domain/backup/**`, `mobile/lib/data/backup/**`, `mobile/test/data/backup/**`, `mobile/test/domain/backup/**`.
- `mobile/pubspec.yaml` ve kilit dosyası: yalnız gerekirse ve yalnız `mobile/AGENTS.md` §6'da onaylı paket (`path_provider`, `path`); neden gerektiği raporda. Başka paket gerekiyorsa uygulayıcı durur.
- Rapor dosyası.
- **Dokunulmaz:** `mobile/lib/data/db/**` (şema, geçiş), `mobile/drift_schemas/**`, `mobile/lib/presentation/**`, `mobile/lib/app/**`, `mobile/lib/l10n/**`, Android manifestleri, var olan testler, `bridge/**`.

## Görevler

1. Denetim ve ret türleri; Y4–Y6, Y9 (önce test).
2. Yedek alma; Y1'in ilk yarısı, Y7, Y8.
3. Geri yükleme; Y1–Y3, P1.
4. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `flutter build apk --debug`. Test sayısı önce (2389) ve sonra yazılır.

Planla kod çelişirse (örnek: `VACUUM INTO` drift üzerinden çalışmıyor, dosya yolu elde edilemiyor) uygulayıcı tahminle ilerlemez; raporu "takıldı" yapar ve durur.

## Kabul

- Vakaların hepsi var ve geçiyor; ret vakalarında hedefin değişmediği bayt karşılaştırmasıyla ölçülüyor.
- Farkta yalnız izinli yollar; var olan 2389 test aynen geçiyor.
- Mimar kendi kopyasında koşar ve en az şu mutasyonları örnekler: (a) `integrity_check` atlanırsa Y4 kırmızı; (b) `foreign_key_check` atlanırsa Y5 kırmızı; (c) boşluk denetimi atlanırsa Y3 kırmızı; (d) kopya yerinde yazılırsa (geçici ad ve yeniden adlandırma yok) Y4'ün "hedef aynı" denetimi kırmızı; (e) sürüm üst sınırı kaldırılırsa Y6 kırmızı.
- İşletim kanıtı satırları mimar ACCEPT yorumunda. Mock ile gerçek sınırı: masaüstü test koşusundaki SQLite, cihazdaki dosya sistemi ve gerçek veri değildir; cihazda geri yükleme provası ayrı kurucu adımıdır.
- Denetçi aynı SHA için ACCEPT veriyor.
