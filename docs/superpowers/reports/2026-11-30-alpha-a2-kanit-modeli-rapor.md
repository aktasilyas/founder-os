# ALPHA-A2 kanıt modeli — rapor

Plan: `docs/superpowers/plans/2026-11-30-alpha-a2-kanit-modeli.md` (blob `b0b0a34`). Issue #154. Dal `is/154-alpha-a2`, taban `6d22745`.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten görev: Görev 3 (depo).
- Sıradaki görev: Görev 4 (teslim).
- Yarım iş: yok.

## Test sayısı

| An | `flutter test` |
|---|---|
| Önce (`6d22745`) | 1314 geçti |
| Görev 1 | 1348 geçti (+34, `test/domain/evidence/evidence_test.dart`) |
| Görev 2 | 1373 geçti (+25: `schema_test.dart` 20, `migration_test.dart` 5; v1→v3 ve v2→v3 `migrateAndValidate` döngüden) |
| Görev 3 | 1398 geçti (+25, `test/data/evidence/evidence_repository_test.dart`) |

Görev 1, 2 ve 3 denetimleri (her biri): `dart format` değişiklik yok, `flutter analyze` sıfır bulgu, `flutter test` yeşil, `flutter build apk --debug` geçti.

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
