# MA-2 raporu: doğrulamada takılan işi telefondan kurtarma, telefon

Plan: `docs/superpowers/plans/2026-11-30-ma-2-dogrulama-kurtarma-telefon.md`. Issue #120. Dal `is/120-ma-2-kurtarma-telefon`. Uygulayan: Claude Code (Sonnet 5.5).

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi, Y-019). Başlangıç: 30 Kasım 2026, 10:04. Bitiş: 10:24 (~20 dk).

## Kaldığı yer

- Son biten görev: Görev 3 (teslim). Taslak PR #121.
- Sıradaki: yok; mimar incelemesi.
- Yarım iş: yok.

## Test sayısı

- Önce: 1237 (`flutter test`, `main` `a594fd1`).
- Sonra: 1260 (+23: ağ geçidi 6, notifier 9, ekran 7, not sayfası 1).

## Teslim denetimleri (`mobile/`)

- `dart format --set-exit-if-changed lib test`: 0 değişiklik.
- `flutter analyze`: sıfır bulgu.
- `flutter test`: 1260/1260.
- `flutter build apk --debug`: derlendi.
- Cihaz ve köprü çalıştırılmadı. Sözleşmeye uyum testlerle: gövdesiz ve notlu istek, kırpma, `201` + çözülemeyen gövde, `409`/`400` metninin `Rejected` gelmesi; uygunluk kuralı (Failed + Verify + madde + fixable) ve olumsuz durumları (iptal, maddesiz, fixable değil, quality yok, başka aşama); eşzamanlı retry'da tek istek; eski köprü (dönen iş verify) iletisi.
- Denetçi sınırı 7'deki "UserFix'ten sonra VerifyFix bütçesinin yeniden açılması" köprü tarafıdır (MA-1); telefonda karşılığı yok.

## Plandan sapmalar

1. **`retry` dönüş türü `Future<TeamJob?>`** (plan yalnız imzayı `retry(jobId, {String? note})` diye veriyordu). Denetçinin 6. sınırı ("başarı iletisi, dönen işin aşamasına göre seçilir") ve sözleşmenin "Telefon yeni işin `stage` alanından geliştiriciye gittiğini anlar" satırı dönen işi gerektiriyor. Bunun için `lib/domain/team/team_decoding.dart`'a tek satırlık `decodeJob` eklendi (kapsam listesinde yok; saf çözücü, mevcut `_job`'u açar). `201` ve çözülemeyen gövde `addRequest` gibi başarıdır (null).
2. **Not kırpılır; boş not gövdesiz gider.** Sözleşmede köprü de kırpıyor; telefon boş notu göndermez, böylece eski köprüyle de aynı istek gider.

3. **`note_sheet.dart`'a `allowEmpty` (varsayılan false).** Plan "mevcut `NoteSheet`" ve "not boş bırakılabilir" diyor; mevcut sayfa boş notta gönder düğmesini kapatıyordu. Dosya kapsam listesinde yok; öteki iki kullanım (Düzelt, istek ekle) değişmedi. Boş gönderimde `onSubmit('')`, ekran bunu gövdesiz istek yapar.
4. **Ret metninin silinmesi.** Plan "sonraki başarılı yenilemede silinir" diyor; ancak reddin kendisi de bir yenileme tetikliyor (`_run`), harfiyen uygulanırsa metin hemen silinirdi. Uygulanan: metin reddedilen işin kimliğiyle tutulur; başarılı yenilemede proje artık takılı değilse ya da son iş değiştiyse silinir, başarılı retry'da da silinir. Yalnız `Rejected` (köprü metni) kalıcı yazılır; `Unreachable` ve beklenmeyen hata eskisi gibi snackbar'dadır.
5. **Başarı iletisi yalnız yeni akışta.** "Geliştiriciye geri gönder" başarısında dönen işin aşaması `develop` ise "Geliştiriciye gönderildi", değilse (eski köprü ya da köprü düzeltmeye göndermedi) "Yeniden sıraya kondu". Düz "Yeniden dene" bugünkü gibi iletisiz kalır.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
