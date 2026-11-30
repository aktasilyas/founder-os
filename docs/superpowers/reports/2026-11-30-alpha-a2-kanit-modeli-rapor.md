# ALPHA-A2 kanıt modeli — rapor

Plan: `docs/superpowers/plans/2026-11-30-alpha-a2-kanit-modeli.md` (blob `b0b0a34`). Issue #154. Dal `is/154-alpha-a2`, taban `6d22745`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi, Codex CTO karşı incelemesi ve `risk:orta` için denetçi ACCEPT).

## Kaldığı yer

- Son biten görev: Görev 4 (teslim). Kod görevlerinin son commit'i `65bf56f`.
- Düzeltme turu R1 bitti (issue #154 yorum 7281927791); aşağıda.
- Düzeltme turu R2 bitti (mimarın R2 yorumu, kaynak Codex CTO karşı kontrolü 7285195762); aşağıda. Son tur.
- Sıradaki görev: yok; taslak PR #165 incelemede.
- Yarım iş: yok.

## Test sayısı

| An | `flutter test` |
|---|---|
| Önce (`6d22745`) | 1314 geçti |
| Görev 1 | 1348 geçti (+34, `test/domain/evidence/evidence_test.dart`) |
| Görev 2 | 1373 geçti (+25: `schema_test.dart` 20, `migration_test.dart` 5; v1→v3 ve v2→v3 `migrateAndValidate` döngüden) |
| Görev 3 | 1398 geçti (+25, `test/data/evidence/evidence_repository_test.dart`) |
| R1 | 1419 geçti (+21: alan +17, depo uçtan uca +4) |
| R2 | 1681 geçti (+262: alan +233, şema +22, depo +7) |

Görev 1, 2, 3 ve teslim denetimleri (her biri, `mobile/` içinde): `dart format` değişiklik yok, `flutter analyze` sıfır bulgu, `flutter test` yeşil, `flutter build apk --debug` geçti.

## Yeni testler

- `test/domain/evidence/evidence_test.dart` (34): tekrar anahtarı aynı/ayrı anahtar tabloları (şema ve alan adı büyük harf, `#`, `utm_*`, sondaki `/`; yol, yolda büyük harf, izleme dışı sorgu, sorgu sırası, iki sondaki `/`), zıt yön, alan sınırları 280/281 ve 500/501 ile boş değerler, `3 − 2 − 1 = 0`, zıt yönde iki giriş sırasında aynı puan, `rankIdeas` üç permütasyon ve eşitlikler, kanıtsız fikir 0, `evidenceFromBrief` boş listeler ve iki kaynak türü.
- `test/data/db/schema_test.dart` (+20, grup `idea_evidence`): her CHECK (tür, yön, güç, iddia ve kaynak uzunluğu ve kırpılmışlık, `brief` ⇔ `brief_suggestion_id` iki yönde), üç FK (sahip, fikir, öneri), UNIQUE (aynı sahip ve fikir; başka fikir ve başka sahip geçer), indeks.
- `test/drift/founder_os/migration_test.dart` (+5): `migrateAndValidate` v1→v3 ve v2→v3; `testWithDataIntegrity` v2→v3 (iki sahip, iki fikir, kabul edilmiş dosya, karar, üç olay); dosya üzerinde v2→v3 üç dava (veri korunur ve `events` yalnız eklenir, yarıda kalmış geçiş, yeniden açılış).
- `test/data/evidence/evidence_repository_test.dart` (25): elle ekleme (geçerli, tekrar, zıt yön, dört geçersiz alan, var olmayan ve başka sahibin fikri), sahiplik, `watchSummaries` yayını, `watchForIdea` sırası, içe aktarma (geçerli, art arda ve örtüşen çağrı, dosya içi tekrar ve geçersiz satır, aktarılmışı elle ekleme, bekleyen, reddedilmiş, önceki tur, dosyasız, eski kabul + yeni bekleyen, aynı turda iki kabul, başka fikir ve başka sahip, var olmayan fikir, olay yazımı başarısızlığında geri alma).

## Düzeltme turu R1

Kaynak: denetçinin `ALPHA-A2/TESLIM` T1 CHALLENGE'ı; mimarın R1 yorumu (#154, 7281927791). Testler önce yazıldı ve kırmızı görüldü: `2026-02-31` 3 Mart'a kayıyordu, boş şikâyet `"Fiyat:"` iddiası oluyordu, bozuk tarih `FormatException` atıyordu.

- `evidenceFromBrief` artık saklanmış ham JSON'u okur ve `({drafts, rejected})` döner. Görüntüleme için olan `decodeStoredBrief` bilinmeyen gücü `weak` yapar; aktarımda öyle bir satır puanlanmaz, atlanır (yorumdaki "bilinmeyen ya da bozuk eski kayıtlar geçerliymiş gibi puanlanmaz"). `decodeStoredBrief` değişmedi.
- `strictUtcDay`: `YYYY-MM-DD` ve geri dönüş denetimi (yıl, ay, gün aynı kalmalı). Eksik, boş, metin olmayan ya da bozuk tarih hata atmaz; satır atlanır.
- Kanıt olamayan satır: nesne değil; kaynak `isFullHttpUrl` değil; tarih geçersiz; sinyalde iddia boş ya da güç bilinmiyor; şikâyette açıklama boş. Teması boş şikâyetin iddiası yalnız açıklamadır.
- Depo: `skipped = rejected + alan sınırı + tekrar`. Elle giriş değişmedi.
- Yeni testler: alan (`evidence_test.dart`, grup `evidenceFromBrief`): artık yıl, dokuz bozuk tarih biçimi (kardeş satır kalır), boş şikâyet, boş tema, boş iddia, http(s) olmayan kaynak, bilinmeyen ya da eksik güç, nesne olmayan öğe, bozuk dosya. Depo (`düzeltme turu R1: uçtan uca`): geçersiz takvim günü, boş şikâyet ve boş tema, saklanmış eski dosyada eksik ve bozuk tarih, hiç geçerli satırı olmayan dosya. Her birinde `added`/`skipped`, olay yükü, ikinci çağrı (`added = 0`, olay yok) ve UTC gün başı doğrulanır.
- Denetimler: format değişiklik yok, analyze sıfır bulgu, `flutter test` 1419 geçti, debug APK geçti.

## Düzeltme turu R2

Kaynak: Codex CTO'nun teslim karşı kontrolü (CHALLENGE, 7285195762); mimarın R2 yorumu. Testler önce yazıldı ve kırmızı görüldü: NUL'lu ve öteki denetim karakterli iddia ve kaynak `validated()`'dan geçiyordu; şema karşılaştırmasında NUL'lu metni Dart kabul ediyor, CHECK reddediyordu.

- `EvidenceDraft.validated()` NUL'u ve sekme, satır sonu, satır başı dışındaki C0 denetim karakterlerini (U+0000–U+001F) iddiada ve kaynakta reddeder: `ValidationError(IdeaField.claim)` ya da `(IdeaField.sourceRef)`. Kırpılmamış girdiye bakılır; Dart `trim()` kenardaki U+000B ve U+000C'yi sessizce silerdi, kural yazıldığı gibi uygulanır.
- Aktarım değişmedi: döngü `ValidationError`'ı zaten `skipped`'a sayıyordu; NUL'lu satır artık CHECK'e varmadan elenir ve geçerli kardeşlerin aktarımını geri aldırmaz. Elle girişte hata döner, kayıt ve olay yazılmaz.
- Şema değişmedi. Dart ⇒ CHECK: Dart'ın kabul ettiği her örneği veritabanı da kabul eder. NUL'u başta ve yalnızken ikisi de reddeder. Ortada ya da sonda NUL'u ve öteki denetim karakterlerini CHECK geçirir, Dart reddeder; Dart bilerek daha katıdır.
- Yeni testler: alan (`evidence_test.dart`, `alan doğrulama`): 29 denetim karakteri × dört konum (yalnız, başta, ortada, sonda) × iki alan, ayrıca iç sekme, satır sonu ve satır başının geçtiği test. Şema (`schema_test.dart`, `idea_evidence`): 11 örnekte iki alan için Dart kararı ile CHECK kararı. Depo: `addManual` için beş yeni geçersiz alan satırı (kayıt ve olay yok); `düzeltme turu R2` grubunda geçerli kardeş + `"\u0000"` iddialı sinyal ve geçerli kardeş + NUL ile başlayan açıklamalı, teması boş şikâyet: ilk aktarım `(added: 1, skipped: 1)` ve bir olay, ikincisi `(added: 0, skipped: 2)` ve olay yok.
- Denetimler: format değişiklik yok, analyze sıfır bulgu, `flutter test` 1681 geçti, debug APK geçti.

## Plandan sapmalar

- `IdeaField` enum'una `claim` ve `sourceRef` eklendi (`idea_errors.dart`). Sözleşme geçersiz alan için `ValidationError` istiyor; bu hata `IdeaField` taşır. `IdeaField` üzerinde kapsamlı `switch` yok, ekran davranışı değişmez.
- `idea_evidence` için sözleşmedeki kısıtlara ek olarak `claim = trim(claim)` ve `source_ref = trim(source_ref)` (CHECK `_len` kısıtları içinde) yazıldı: sözleşme iki alanı "kırpılmış" diyor; veritabanı da bunu zorlar. `brief_suggestion_id` için `suggestions(id)` yabancı anahtarı eklendi (sözleşme "FK `suggestions`").
- `migration_test.dart` içindeki var olan üç v1 dosya davasında beklenen sürüm 2 → 3 yapıldı (açılış artık güncel sürüm v3'e çıkar). Davaların içeriği değişmedi.
- Görev 1'de kod testlerden önce yazıldı (mobil AGENTS §4.2 sırası tutulmadı); testler sonra yazıldı ve bir test kırmızı görüldü (aşağıda), düzeltildi.

- İçe aktarmada alan kuralını geçmeyen dosya satırı (boş ya da 280 karakteri aşan iddia, 500 karakteri aşan kaynak) kanıt olamaz; atlanır ve `skipped` sayısına girer. Sözleşme `skipped` için yalnız tekrarı anıyor; araştırma dosyası doğrulaması bu uzunlukları sınırlamıyor (`brief_validation.dart` `_string`). Bkz. Mimara sorular 2.
- Aktarılabilir dosya hiç yoksa `BriefStateError('', expired)` atılır; dosya varsa (bekleyen, reddedilmiş, önceki turda kabul edilmiş) fikrin en yeni dosyasının kimliği ve durumu taşınır. `BriefStateError` bir öneri kimliği istiyor; sözleşme bu durumu ayrıca tanımlamıyor.
- Depo testlerinde ikinci bir araştırmadaki fikir, araştırma sınırı (1) yüzünden kural yolu yerine doğrudan SQL ile araştırmaya alınır; "önceki tur" davası da `research_started_at` değerini SQL ile ileri taşır. İkisi de yalnız test fikstürüdür.

## Sorunlar

- Çözülen: iddia anahtarında `"AÇIK".toLowerCase()` Dart'ta `"açik"` verir, `"açık"` vermez. Sözleşme `toLowerCase()` diyor; Türkçe I/ı ve İ/i eşleşmesi kapsam dışı. Test bu harfleri kullanmayacak biçimde yazıldı. Bkz. Mimara sorular 1.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Yok (kurucu yükü yok).

## Mimara sorular

1. İddia anahtarı yerel ayardan bağımsız `toLowerCase()` kullanır: "AÇIK" ile "açık" ayrı anahtardır. Türkçe büyük harf eşleşmesi istenirse sonraki dilimde anahtara I→ı, İ→i dönüşümü eklenebilir; eklenirse var olan anahtarlar yeniden hesaplanmalı.
2. İçe aktarmada sınırı aşan dosya satırları atlanıyor (`skipped`). A3 ekranında "atlandı" sayısı tekrar ile geçersizi ayırmıyor; ayırmak istenirse dönüş tipine üçüncü sayı eklenebilir.
3. `watchImportable` yalnız "bu turda kabul edilmiş dosya var mı" sorusunu yanıtlar; dosyanın bütün satırları zaten aktarılmışsa da `true` döner (aktarım `added = 0` verir). A3 düğmesi için bu yeterli mi?
