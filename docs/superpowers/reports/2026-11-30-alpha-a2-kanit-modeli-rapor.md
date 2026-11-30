# ALPHA-A2 kanıt modeli — rapor

Plan: `docs/superpowers/plans/2026-11-30-alpha-a2-kanit-modeli.md` (blob `b0b0a34`). Issue #154. Dal `is/154-alpha-a2`, taban `6d22745`.

## Durum

Sürüyor.

## Kaldığı yer

- Son biten görev: Görev 2 (şema ve geçiş).
- Sıradaki görev: Görev 3 (depo).
- Yarım iş: yok.

## Test sayısı

| An | `flutter test` |
|---|---|
| Önce (`6d22745`) | 1314 geçti |
| Görev 1 | 1348 geçti (+34, `test/domain/evidence/evidence_test.dart`) |
| Görev 2 | 1373 geçti (+25: `schema_test.dart` 20, `migration_test.dart` 5; v1→v3 ve v2→v3 `migrateAndValidate` döngüden) |

Görev 1 ve 2 denetimleri (her biri): `dart format` değişiklik yok, `flutter analyze` sıfır bulgu, `flutter test` yeşil, `flutter build apk --debug` geçti.

## Plandan sapmalar

- `IdeaField` enum'una `claim` ve `sourceRef` eklendi (`idea_errors.dart`). Sözleşme geçersiz alan için `ValidationError` istiyor; bu hata `IdeaField` taşır. `IdeaField` üzerinde kapsamlı `switch` yok, ekran davranışı değişmez.
- `idea_evidence` için sözleşmedeki kısıtlara ek olarak `claim = trim(claim)` ve `source_ref = trim(source_ref)` (CHECK `_len` kısıtları içinde) yazıldı: sözleşme iki alanı "kırpılmış" diyor; veritabanı da bunu zorlar. `brief_suggestion_id` için `suggestions(id)` yabancı anahtarı eklendi (sözleşme "FK `suggestions`").
- `migration_test.dart` içindeki var olan üç v1 dosya davasında beklenen sürüm 2 → 3 yapıldı (açılış artık güncel sürüm v3'e çıkar). Davaların içeriği değişmedi.
- Görev 1'de kod testlerden önce yazıldı (mobil AGENTS §4.2 sırası tutulmadı); testler sonra yazıldı ve bir test kırmızı görüldü (aşağıda), düzeltildi.

## Sorunlar

- Çözülen: iddia anahtarında `"AÇIK".toLowerCase()` Dart'ta `"açik"` verir, `"açık"` vermez. Sözleşme `toLowerCase()` diyor; Türkçe I/ı ve İ/i eşleşmesi kapsam dışı. Test bu harfleri kullanmayacak biçimde yazıldı. Bkz. Mimara sorular 1.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Yok (kurucu yükü yok).

## Mimara sorular

1. İddia anahtarı yerel ayardan bağımsız `toLowerCase()` kullanır: "AÇIK" ile "açık" ayrı anahtardır. Türkçe büyük harf eşleşmesi istenirse sonraki dilimde anahtara I→ı, İ→i dönüşümü eklenebilir; eklenirse var olan anahtarlar yeniden hesaplanmalı.
