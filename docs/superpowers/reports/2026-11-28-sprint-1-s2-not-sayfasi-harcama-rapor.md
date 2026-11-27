# SPRINT-1 / S2 raporu: not sayfası, D17 harcama, D3 kusurları

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s2-not-sayfasi-harcama.md` · Issue #37 · Dal `is/37-s2-not-sayfasi-harcama` · Taban `449b9b2`

## Durum

Sürüyor.

## Kaldığı yer

- Son biten görev: Görev 1 (not sayfası bileşeni).
- Sıradaki görev: Görev 2 (eylemler ve hata eşlemesi).
- Yarım kalan iş: yok.

## Görevler

| Görev | Durum | Commit | Denetim |
|---|---|---|---|
| 1. Not sayfası (D14–D15) | bitti | (bu commit) | biçim, analiz temiz; `note_sheet_test.dart` 9/9; tam koşu tabanda 1041/1041 |

### Görev 1

- Yeni `lib/presentation/team/widgets/note_sheet.dart`: `showNoteSheet(...)` ve `NoteSheet`. Parametreler: başlık, açıklama, alan etiketi, ipucu satırı (isteğe bağlı rol avatarı + metin), düğme metni, `onSubmit` (`Future<String?>`; dönen metin hata, `null` başarı). Başarıda `true` ile kapanır, vazgeçilirse `false`.
- Not alanı en az 4, en çok 8 satır; `maxLength: 500` (fazlası yazılamaz), sağ altta `"<n>/500"` (`noteCounter`, yeni ARB anahtarı). Gönderilen not kırpılır.
- Düğme kırpılmış not boşken ve istek sürerken kapalı; çift dokunuş tek `onSubmit`. Hata metni düğmenin üstünde (`statusNoGoFg`, `liveRegion`), not korunur, yeniden gönderim yalnız dokunuşla.
- Düzen: başlık, açıklama, alan ve ipucu kayan bölümde; hata ve düğme altta sabit, sayfa `viewInsets` kadar yukarıda (klavyenin üstünde).
- Testler: boş/boşluk notta kapalı; sayaç; 500 sınırı; en az 4 satır; çift dokunuş; hata; başarı ve vazgeç; metin ölçeği 2.0 + 320 dp; klavye açıkken düğme görünür ve 48 dp.

## Plandan sapmalar

- Görev 1: bileşen testten önce yazıldı; testler ilk koşuda yeşil geçti, "kırmızı" adımı ayrıca görülmedi. Testler bileşenin davranışını tek tek denetliyor; sonraki görevlerde sıra plana uygun tutulacak.

## Sorunlar

- Çözülen: ilk `flutter test` denemesi arka planda süren taban koşusu `build/native_assets/windows/sqlite3.dll` dosyasını tuttuğu için başlayamadı ("Flutter failed to delete file"). Taban koşusu bitince yeniden koşuldu, geçti.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Telefonda kabul S5'te.

## Mimara sorular

Yok.
